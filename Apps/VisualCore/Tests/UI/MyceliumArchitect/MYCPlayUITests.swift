// MYCPlayUITests — feature 519 (R02-G22-09) T-R02G2209-004, modelled on feature 509 (`BGPlayUITests`): Mycelium
// Architect (R02-G22) played in the one app. A fresh start (erased data, `MYC.fresh`) opens level 1 not won, with its
// budget of 9 whole (the header `actions` reads "Level 1 · 9 of 9 actions left"), the direction north (the `direction`
// value "direction north, 1 of 8") and the tutorial shown; the tutorial is dismissed and level 1's certified
// plan (pinned in `MYC.levelOnePlan` from docs/games/mycelium-architect/levels/001.witness.json: a seed east,
// `root.seed [2]`, then the run) is played with the panel: Direction + is pressed until the `direction` value reads
// "direction east, 3 of 8" (presentation only, no action spent, each move counted only when the value moves, a lost
// tap retried); Seed is pressed, counting only when the actions-left count of the header's `actions` text moves from 9
// to 8 (a lost tap retried a bounded number of times, never once Seed's value reads "east, seeded"); finally Run ends
// the level without spending an action. The canvas description (`MyceliumArchitectPresenter.describe`) reports "Every
// terminal was reached and opened.", the `status` text reads "Won", the `stars` text reads "Best: 3 of 3 stars" (one
// action, the certified count) and no failure explanation (`explanation`) shows; the level picker then steps to level
// 2 and no further (the frontier), and level 1 reads "Level 1, band 1, 3 of 3 stars". After a relaunch without the
// reset (`MYC.reopen`, which backgrounds the app before it ends it) the stored progress is read from the level picker:
// level 2 is still reachable and level 1 keeps its three stars.
// Short bounded waits; each test under 90 s apart from the automation-session setup of each launch. System
// accessibility audits wait for the device campaign (owner ruling of 2026-11-13).
import XCTest

/// The play interface tests of Mycelium Architect: level 1 won with its certified plan, and the win kept over a
/// relaunch.
final class MYCPlayUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// Level 1's certified plan played with Direction +, Seed and Run wins with three stars and opens level 2.
    @MainActor
    func testPlayingLevelOneCertifiedPlanWinsWithThreeStars() {
        let app = MYC.winLevelOne()
        XCTAssertEqual(MYC.value(app, "next-level"), "level 2", "Next level offers level 2")
        XCTAssertFalse(MYC.control(app, "explanation").exists, "a win shows no failure explanation")
        MYC.checkLevelPicker(app)
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
    }

    /// The win survives a relaunch: level 2 stays open and level 1 keeps its three stars.
    @MainActor
    func testProgressSurvivesARelaunch() {
        let first = MYC.winLevelOne()
        let app = MYC.reopen(first)
        MYC.checkLevelPicker(app)
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
    }
}

extension MYC {
    /// Checks the progress through the level picker: it steps to level 2 and no further (level 2 is the frontier), and
    /// back to level 1, which shows its three stars.
    @MainActor
    static func checkLevelPicker(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let two = pickLevel(app, 2, file: file, line: line)
        XCTAssertTrue(two.hasPrefix("Level 2, band"), "the level picker reaches level 2: \(two)", file: file,
                      line: line)
        let beyond = press(app, "level-picker", up: true)
        XCTAssertTrue(beyond.hasPrefix("Level 2, band"), "the level picker stops at the frontier: \(beyond)",
                      file: file, line: line)
        let one = pickLevel(app, 1, file: file, line: line)
        XCTAssertEqual(one, levelOneThreeStars, "level 1 keeps its three stars", file: file, line: line)
    }
}
