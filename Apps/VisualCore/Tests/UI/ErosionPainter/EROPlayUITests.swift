// EROPlayUITests — feature 529 (R02-G23-09) T-R02G2309-004 (FR-R02G2309-002; clarification Q2), modelled on feature
// 519 (`MYCPlayUITests`): Erosion Painter (R02-G23) played in the one app. A fresh start (erased data, `ERO.fresh`)
// opens level 1 not won, with its budget of 9 whole (the header `actions` reads "Level 1: 9 of 9 actions left"), the
// cursor on column 1, row 1 (the `column` value starts "column 1 of 6", the `row` value "row 1 of 6") and the tutorial
// shown; the tutorial is dismissed and level 1's certified plan (pinned in `ERO.levelOnePlan` from
// docs/games/erosion-painter/levels/001.witness.json: a spillway on column 3, row 2, `cell.spillway [2, 1]`, then the
// run) is played with the panel: Column + is pressed until the `column` value starts "column 3 of 6" and Row + until
// the `row` value starts "row 2 of 6" (presentation only, no action spent, each move counted only when the value
// moves, a lost tap retried); Spillway is pressed, counting only when the actions-left count of the header's `actions`
// text moves from 9 to 8 (a lost tap retried a bounded number of times, never once the cursor cell's words changed);
// finally Run ends the level without spending an action. The canvas description (`ErosionPainterPresenter.describe`)
// reports "The target canyon was carved.", the `status` text reads "Won", the `stars` text reads "Best: 3 of 3 stars"
// (one action, the certified count) and no failure line or explanation (`failure`) shows; the picked level then moves
// to level 2 and no further (the frontier) with Level +, and level 1 reads "Level 1, band 1, 3 of 3 stars". After a
// relaunch without the reset (`ERO.reopen`, which backgrounds the app before it ends it) the stored progress is read
// from the picked level: level 2 is still reachable and level 1 keeps its three stars.
// Short bounded waits; each test under 90 s apart from the automation-session setup of each launch. System
// accessibility audits wait for the device campaign (owner ruling of 2026-11-13).
import XCTest

/// The play interface tests of Erosion Painter: level 1 won with its certified plan, and the win kept over a relaunch.
final class EROPlayUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// Level 1's certified plan played with Column +, Row +, Spillway and Run wins with three stars and opens level 2.
    @MainActor
    func testPlayingLevelOneCertifiedPlanWinsWithThreeStars() {
        let app = ERO.winLevelOne()
        XCTAssertEqual(ERO.value(app, "next-level"), "level 2", "Next level offers level 2")
        XCTAssertFalse(ERO.control(app, "failure").exists, "a win shows no failure line or explanation")
        ERO.checkLevelPicker(app)
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
    }

    /// The win survives a relaunch: level 2 stays open and level 1 keeps its three stars.
    @MainActor
    func testProgressSurvivesARelaunch() {
        let first = ERO.winLevelOne()
        let app = ERO.reopen(first)
        ERO.checkLevelPicker(app)
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
    }
}

extension ERO {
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
