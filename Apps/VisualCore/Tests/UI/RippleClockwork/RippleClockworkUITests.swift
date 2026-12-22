// RippleClockworkUITests — feature R03-G02-10 T-R03G0210-015 (agent J) (US1; FR-R03G0210-011; research R7),
// modelled on `HarmonicHelixUITests` (R03-G01-10 T-R03G0110-013): Ripple Clockwork (R03-G02), the premium candidate,
// played inside the one app. A fresh start (`-vcResetData`, `-vcSkipWelcome`) with `-vcCandidates` (DebugLaunch: the
// candidates' catalog entries become available and are registered) and `-uitestEntitlement premium`
// (EntitlementFixture: the fake store owns the premium unlock) shows the Ripple Clockwork tile
// (`vc.tile.r03-g02.ripple-clockwork`); tapping it opens the experience route. The tile is tapped rather than opened
// with `-openExperience`: the debug open runs right after `startStore()`, before the fake store's first answer, so a
// premium id could still read as locked there; a paywall that shows anyway is closed and the tile tapped again (at
// most 3 times).
//
// The first frame: the session canvas (`session.canvas`) exists, the preparation view is gone, no failure view shows
// and the canvas is labelled with the presenter's summary (not the bare id the host falls back to).
//
// Level rc-001 is solved with its certified witness, panel BUTTONS only (no segmented picker, no drag on the canvas,
// no timing): `Packages/ExperiencesRound03/RippleClockwork/Core/Resources/RippleClockworkCurriculum.json`, entry 0
// (`rc-001`, idea `oneDial`, budget 8, one dial on gear 0: start step 1 of 0 … 15, target dial steps [5], no
// selectors) certifies `moves` [[0, 1], [0, 1], [0, 1], [0, 1]] (`moveCount` 4). A move [control, delta] with control
// below the dial count turns that dial by delta, else shifts selector (control − dials) by delta; rc-001 has one dial,
// so every move is dial 0 by +1, that is one press of dial 1's plus stepper (`rc.dial.0.plus`, `dial.turn [0, 1]`):
// step 1 → 2 → 3 → 4 → 5. Then one press of Commit (`rc.commit`, `play.commit`). A tap counts only when the dial
// reading (`rc.dial.0`, when the panel has one) or else the canvas summary moves; a lost tap is retried at most 3
// times and never once the value moved, so no second turn is ever made. Solved: the status (`rc.status`) label
// contains "Solved", or the guide (`rc.guide.text`) or canvas summary shows `ClockFeedback.solvedSentence`
// ("The wave point holds in every node, in order: solved."); a screenshot of the solved level is attached and kept.
//
// The panel's identifiers are assumed from the presenter's design (T-R03G0210-010, written in parallel):
// `rc.dial.<i>.plus`, `rc.dial.<i>.minus`, `rc.selector.<i>.plus`, `rc.selector.<i>.minus`, `rc.commit`,
// `rc.status`, the optional reading `rc.dial.<i>`. Each is found either as the bare identifier or as the last part of
// the port's `experience.r03-g02.ripple-clockwork.<name>` form, so either naming works. Short bounded waits; the test
// stays under 90 s apart from the launch. System accessibility audits wait for the device campaign (owner ruling of
// 2026-11-13). Simulator evidence only, never device evidence.
//
// R03-G09-10 T-R03G0910-018 (agent H): the helper block (launch and tile tap, first frame, panel reveal, buttons,
// presses, Commit, the solved reading, the screenshot) is the shared `PuzzlePanelUI` (lift D5, `PuzzlePanelUI.swift`)
// on this file's `panel`; the test method, the press plan, the panel identifiers, the waits and the failure texts are
// unchanged.
import Foundation
import XCTest

/// The interface test of Ripple Clockwork: opened with the premium fixture, first frame, rc-001 solved with buttons.
final class RippleClockworkUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// The candidate opens with the premium entitlement, draws its first frame and solves rc-001 by its certified
    /// witness (four presses of dial 1's plus stepper, then Commit); the solved status appears.
    @MainActor
    func testPremiumCandidateOpensAndSolvesLevelOneWithPanelButtons() {
        let app = RC.open()
        let opening = RC.summary(app).lowercased()
        XCTAssertTrue(opening.contains(RC.levelOneName) || opening.contains("level 1"),
                      "the canvas names level rc-001: \(RC.summary(app))")
        XCTAssertFalse(RC.solvedShown(app), "a fresh rc-001 is not solved")
        for move in RC.levelOnePlan {
            XCTAssertTrue(RC.press(app, move), "\(move.what) is played once")
        }
        XCTAssertTrue(RC.commit(app),
                      "Commit solves rc-001: status '\(RC.statusText(app))', canvas '\(RC.summary(app))'")
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
        RC.attachScreenshot(app, named: "ripple-clockwork-rc-001-solved", to: self)
    }
}

/// Launch arguments, identifiers, the rc-001 witness and helpers of the Ripple Clockwork interface test. The namespace
/// `RC` is used by no other interface test.
enum RC {
    /// One certified move of rc-001: the button pressed and the words of the move.
    struct Move: Equatable {
        /// The panel name of the button pressed.
        let button: String
        /// The panel name of the reading the press moves (a dial or selector reading).
        let reading: String
        /// The words of the move, for failure messages.
        let what: String
    }

    /// The experience's id in the catalog.
    static let experienceID = "r03-g02.ripple-clockwork"
    /// A first start with erased data, the candidates available and the premium unlock owned.
    static let fresh = [VC.reset, VC.skipWelcome, "-vcCandidates", "-uitestEntitlement", "premium"]
    /// The level id of rc-001 as the summary names it.
    static let levelOneName = "rc-001"
    /// The panel name of Commit (`play.commit`).
    static let commitName = "rc.commit"
    /// The panel name of the status text.
    static let statusName = "rc.status"
    /// The guide sentence label (`RippleClockworkGuideView`, prefix "rc").
    static let guideTextID = "rc.guide.text"
    /// The word the status shows once the level is solved (case-sensitive, so "unsolved" does not match).
    static let solvedWord = "Solved"
    /// The feedback sentence of a solved check (`ClockFeedback.solvedSentence`).
    static let solvedSentence = "The wave point holds in every node, in order: solved."

    /// The panel name of dial `index`'s plus or minus stepper (`dial.turn [index, ±1]`).
    static func dial(_ index: Int, plus: Bool) -> String { "rc.dial.\(index).\(plus ? "plus" : "minus")" }
    /// The panel name of selector `index`'s plus or minus stepper (`selector.shift [index, ±1]`).
    static func selector(_ index: Int, plus: Bool) -> String { "rc.selector.\(index).\(plus ? "plus" : "minus")" }

    /// The certified witness of rc-001 (curriculum entry 0, read 2026-12-03): `[control, delta]` pairs; rc-001 has
    /// one dial, so control 0 is dial 0. Every delta is ±1, one button press each.
    static let levelOneWitness: [[Int]] = [[0, 1], [0, 1], [0, 1], [0, 1]]
    /// The dial count of rc-001 (controls below it are dials, the rest selectors).
    static let levelOneDials = 1

    /// rc-001's certified presses, in the witness's order (dial 0: step 1 → 5); Commit follows them.
    static let levelOnePlan: [Move] = plan(levelOneWitness, dials: levelOneDials)

    /// The presses of `witness` (`[control, delta]` pairs) on a level with `dials` dials: |delta| presses of the
    /// plus (delta > 0) or minus stepper of the dial `control`, or of selector `control − dials`. A plain loop keeps
    /// the type checker fast.
    static func plan(_ witness: [[Int]], dials: Int) -> [Move] {
        var moves: [Move] = []
        for (offset, move) in witness.enumerated() {
            let control = move[0]
            let delta = move[1]
            let isDial = control < dials
            let index = isDial ? control : control - dials
            let button = isDial ? dial(index, plus: delta > 0) : selector(index, plus: delta > 0)
            let reading = isDial ? "rc.dial.\(index)" : "rc.selector.\(index)"
            let kind = isDial ? "dial" : "selector"
            let sign = delta > 0 ? "+1" : "\u{2212}1"
            for press in 0..<abs(delta) {
                let what = "move \(offset + 1) press \(press + 1): \(kind) \(index + 1) by \(sign)"
                moves.append(Move(button: button, reading: reading, what: what))
            }
        }
        return moves
    }

    /// The panel of this test for the shared helper `PuzzlePanelUI` (D5): the Ripple Clockwork tile (the second premium
    /// tile, after the 50 free ones), Commit, the status, the guide sentence and the solved texts above.
    static let panel = PuzzlePanelUI.Panel(
        naming: .scaffold, prefix: "rc.", experienceID: experienceID, displayName: "Ripple Clockwork",
        commitName: commitName, statusName: statusName, messageName: nil, movesName: nil, guideTextID: guideTextID,
        solvedSentence: solvedSentence, solvedWord: solvedWord)

    /// The canvas summary (the presenter's description), or "".
    @MainActor
    static func summary(_ app: XCUIApplication) -> String { PuzzlePanelUI.summary(app) }

    /// The status text, or "".
    @MainActor
    static func statusText(_ app: XCUIApplication) -> String { PuzzlePanelUI.statusText(app, panel) }

    /// Whether the status says "Solved" or the solved sentence shows in the guide or the canvas summary.
    @MainActor
    static func solvedShown(_ app: XCUIApplication) -> Bool { PuzzlePanelUI.solvedShown(app, panel) }

    /// Launches a fresh app, taps the Ripple Clockwork tile (closing a paywall that shows before the store answered)
    /// and waits for the first frame.
    @MainActor
    static func open(file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        PuzzlePanelUI.open(panel, arguments: fresh, file: file, line: line)
    }

    /// Plays one certified press: the button is tapped until its reading (or, without one, the canvas summary) moves,
    /// at most 3 taps and never once it moved; true when it moved.
    @MainActor
    static func press(_ app: XCUIApplication, _ move: Move, file: StaticString = #filePath,
                      line: UInt = #line) -> Bool {
        PuzzlePanelUI.press(app, panel, button: move.button, reading: move.reading,
                            what: move.what, file: file, line: line)
    }

    /// Taps Commit until the level reads solved, at most 3 taps (a commit after the solve is refused and changes
    /// nothing); true when it does.
    @MainActor
    static func commit(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) -> Bool {
        PuzzlePanelUI.commit(app, panel, file: file, line: line)
    }

    /// Adds a screenshot that is kept with the result.
    @MainActor
    static func attachScreenshot(_ app: XCUIApplication, named name: String, to test: XCTestCase) {
        PuzzlePanelUI.attachScreenshot(app, named: name, to: test)
    }
}
