// CQPlayUITests — feature 539 (R02-G24-09) T-R02G2409-004 (agent C; FR-R02G2409-002; clarification Q2), modelled on
// feature 529 (`EROPlayUITests`): Crystal Quarry (R02-G24) played in the one app. A fresh start (erased data,
// `CQ.fresh`) opens level 1 not won, with its budget of 9 whole (the header `actions` reads "Level 1: 9 of 9 actions
// left"), the cursor on column 1, row 1 (the `column` value starts "column 1 of 5", the `row` value "row 1 of 4") and
// the tutorial shown; the tutorial is dismissed and level 1's certified plan (pinned in `CQ.levelOnePlan` from
// docs/games/crystal-quarry/levels/001.witness.json: `split (2, 0)`, `lift (2, 0)`, then the commit) is played with
// the panel: the `plane` value starts "plane 1 of 3" (the default plane; no Plane or Rotate press); Column + is pressed
// until the `column` value starts "column 3 of 5" while the `row` value stays "row 1 of 4" (presentation only, no
// action spent, each move counted only when the value moves, a lost tap retried at most 3 times); Split is pressed,
// counting only when the actions-left count of the header's `actions` text moves from 9 to 8, then Lift, counting
// only when it moves from 8 to 7 (a lost tap retried a bounded number of times, never once the `plan` text changed);
// finally Commit ends the level without spending an action. The canvas description (`CrystalQuarryPresenter.describe`)
// reports "The slate parted and every target gem is exposed.", the `status` text reads "Won", the `stars` text reads
// "Best: 3 of 3 stars" (two actions, the certified count) and no failure line or explanation (`failure`) shows; Next
// level offers level 2; the picked level then moves to level 2 and no further (the frontier) with Level +, and level 1
// reads "Level 1, band 1, 3 of 3 stars". After a relaunch without the reset (`CQ.reopen`, which backgrounds the app
// before it ends it) the stored progress is read from the picked level: level 2 is still reachable and level 1 keeps
// its three stars. Short bounded waits; each test under 90 s apart from the automation-session setup of each launch.
// System accessibility audits wait for the device campaign (owner ruling of 2026-11-13).
import XCTest

/// The play interface tests of Crystal Quarry: level 1 won with its certified plan, and the win kept over a relaunch.
final class CQPlayUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// Level 1's certified plan played with Column +, Split, Lift and Commit wins with three stars and opens level 2.
    @MainActor
    func testPlayingLevelOneCertifiedPlanWinsWithThreeStars() {
        let app = CQ.winLevelOne()
        XCTAssertEqual(CQ.value(app, "next-level"), "level 2", "Next level offers level 2")
        XCTAssertFalse(CQ.control(app, "failure").exists, "a win shows no failure line or explanation")
        CQ.checkLevelPicker(app)
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
    }

    /// The win survives a relaunch: level 2 stays open and level 1 keeps its three stars.
    @MainActor
    func testProgressSurvivesARelaunch() {
        let first = CQ.winLevelOne()
        let app = CQ.reopen(first)
        CQ.checkLevelPicker(app)
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
    }
}

extension CQ {
    /// Checks the progress through the level picker: Level + moves the picked level to level 2 and no further (level 2
    /// is the frontier), and Level - back to level 1, which shows its three stars.
    @MainActor
    static func checkLevelPicker(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let two = pickLevel(app, 2, file: file, line: line)
        XCTAssertTrue(two.hasPrefix("Level 2, band"), "the level picker reaches level 2: \(two)", file: file,
                      line: line)
        // One tap only: at the frontier the value must not move, so a retry would only cost time.
        let beyond = press(app, "level-plus", watching: "level-picked", tries: 1, file: file, line: line)
        XCTAssertTrue(beyond.hasPrefix("Level 2, band"), "the level picker stops at the frontier: \(beyond)",
                      file: file, line: line)
        let one = pickLevel(app, 1, file: file, line: line)
        XCTAssertEqual(one, levelOneThreeStars, "level 1 keeps its three stars", file: file, line: line)
    }
}
