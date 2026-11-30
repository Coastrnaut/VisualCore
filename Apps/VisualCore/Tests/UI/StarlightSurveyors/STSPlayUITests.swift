// STSPlayUITests — feature 549 (R02-G25-09) T-R02G2509-005 (agent C; FR-R02G2509-002, 007, 008; clarification Q2;
// research R2, R8), modelled on feature 539 (`CQPlayUITests`): Starlight Surveyors (R02-G25) played in the one app. A
// fresh start (erased data, `STS.fresh`) opens level 1 not won, with its budget of 9 whole (the header `actions` reads
// "Level 1: 9 of 9 actions left"), gimbal x at "235°", gimbal z at "280°", the zoom at "2.5×, setting 2 of 2", no Turn
// Y row and the tutorial shown; the tutorial is dismissed and level 1's certified plan (pinned in `STS.levelOnePlan`
// from docs/games/starlight-surveyors/levels/001.witness.json: `turn (x, +1)`, `turn (z, −1)`, `zoom (−1)`, then the
// lock and the commit) is played with the panel: Turn X + (`turn-x-plus`) counts only when `gimbal-x` reads "240°" and
// the actions left of the header move 9 → 8, Turn Z − (`turn-z-minus`) only when `gimbal-z` reads "275°" and 8 → 7,
// Zoom − (`zoom-minus`) only when `zoom` reads "2×, setting 1 of 2" and 7 → 6 (a lost tap retried at most 3 times
// while neither value moved, never once one moved); no Turn Y or Zoom + press. Lock's value (`lock`) then ends "would
// pass"; Lock is pressed until Unlock's value (`unlock`) reads "1 of 1 checkpoints locked" (no action spent); finally
// Commit ends the level without spending an action. The canvas description (`StarlightSurveyorsPresenter.describe`)
// reports "Every required star lies inside its lens at every checkpoint.", the `status` text reads "Won", the `stars`
// text reads "Best: 3 of 3 stars" (three actions, the certified length) and no failure line or explanation (`failure`)
// shows; Next level offers level 2; the picked level then moves to level 2 and no further (the frontier) with Level +,
// and level 1 reads "Level 1, band 1, 3 of 3 stars". After a relaunch without the reset (`STS.reopen`, which
// backgrounds the app before it ends it) the stored progress is read from the picked level: level 2 is still reachable
// and level 1 keeps its three stars. Short bounded waits; each test under 90 s apart from the automation-session setup
// of each launch. System accessibility audits wait for the device campaign (owner ruling of 2026-11-13).
import XCTest

/// The play interface tests of Starlight Surveyors: level 1 won with its certified plan, and the win kept over a
/// relaunch.
final class STSPlayUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// Level 1's certified plan played with Turn X +, Turn Z −, Zoom −, Lock and Commit wins with three stars and opens
    /// level 2.
    @MainActor
    func testPlayingLevelOneCertifiedPlanWinsWithThreeStars() {
        let app: XCUIApplication = STS.winLevelOne()
        XCTAssertEqual(STS.value(app, "next-level"), "level 2", "Next level offers level 2")
        XCTAssertFalse(STS.control(app, "failure").exists, "a win shows no failure line or explanation")
        STS.checkLevelPicker(app)
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
    }

    /// The win survives a relaunch: level 2 stays open and level 1 keeps its three stars.
    @MainActor
    func testProgressSurvivesARelaunch() {
        let first: XCUIApplication = STS.winLevelOne()
        let app: XCUIApplication = STS.reopen(first)
        STS.checkLevelPicker(app)
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
    }
}

extension STS {
    /// Checks the progress through the level picker: Level + moves the picked level to level 2 and no further (level 2
    /// is the frontier), and Level - back to level 1, which shows its three stars.
    @MainActor
    static func checkLevelPicker(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let two: String = pickLevel(app, 2, file: file, line: line)
        XCTAssertTrue(two.hasPrefix("Level 2, band"), "the level picker reaches level 2: \(two)", file: file,
                      line: line)
        // One tap only: at the frontier the value must not move, so a retry would only cost time.
        let beyond: String = press(app, "level-plus", watching: "level-picked", tries: 1, file: file, line: line)
        XCTAssertTrue(beyond.hasPrefix("Level 2, band"), "the level picker stops at the frontier: \(beyond)",
                      file: file, line: line)
        let one: String = pickLevel(app, 1, file: file, line: line)
        XCTAssertEqual(one, levelOneThreeStars, "level 1 keeps its three stars", file: file, line: line)
    }
}
