// PrismSymphonyUITests — feature R03-G03-10 T-R03G0310-014 (agent J) (US1; FR-R03G0310-011), modelled on
// `RippleClockworkUITests` (R03-G02-10 T-R03G0210-015): Prism Symphony (R03-G03), the premium candidate, played inside
// the one app. A fresh start (`-vcResetData`, `-vcSkipWelcome`) with `-vcCandidates` (DebugLaunch: the candidates'
// catalog entries become available and are registered) and `-uitestEntitlement premium` (EntitlementFixture: the fake
// store owns the premium unlock) shows the Prism Symphony tile (`vc.tile.r03-g03.prism-symphony`); tapping it opens
// the experience route. The tile is tapped rather than opened with `-openExperience`: the debug open runs right after
// `startStore()`, before the fake store's first answer, so a premium id could still read as locked there; a paywall
// that shows anyway is closed and the tile tapped again (at most 3 times).
//
// The first frame: the session canvas (`session.canvas`) exists, the preparation view is gone, no failure view shows
// and the canvas is labelled with the presenter's summary (not the bare id the host falls back to).
//
// Level ps-001 is solved with its certified witness, panel BUTTONS only (no segmented picker, no twist or drag on the
// canvas, no timing): `Packages/ExperiencesRound03/PrismSymphony/Core/Resources/PrismSymphonyCurriculum.json`, entry
// 0 (`ps-001`, idea `oneChord`, budget 7, three prisms: prism 0 allowed [3, 6, 8, 9] from index 0, prism 1 allowed
// [3, 6, 9, 10] from index 2, prism 2 fixed at [2]; target [1, 0, 0]) certifies `turns` [[0, 1], [1, 1], [1, 1]]
// (`turnCount` 3). A turn [prism, delta] is `prism.turn [prism, delta]`, that is one press of that prism's forward
// button (`ps.prism.<i>.plus`; the press selects the prism and turns it by +1): prism 0 forward once, then prism 1
// forward twice. Then one press of Commit (`ps.commit`, `play.commit`). A tap counts only when the prism's reading
// (`ps.prism.<i>`, when the panel has one) or else the canvas summary moves; a lost tap is retried at most 3 times
// and never once the value moved, so no second turn is ever made. Solved: the status (`ps.status`) label contains
// "Solved", or the guide (`ps.guide.text`) or canvas summary shows the solved sentence ("Every ring sounds its chord:
// solved."); a screenshot of the solved level is attached and kept.
//
// The panel's identifiers are assumed from the presenter's design (T-R03G0310-009, written in parallel), the "ps."
// twins of Ripple Clockwork's "rc." identifiers: `ps.prism.<i>.plus`, `ps.prism.<i>.minus`, `ps.commit`,
// `ps.status`, the optional reading `ps.prism.<i>`. Each is found either as the bare identifier or as the last part
// of the port's `experience.r03-g03.prism-symphony.<name>` form, so either naming works. Short bounded waits; the
// test stays under 90 s apart from the launch. System accessibility audits wait for the device campaign (owner ruling
// of 2026-11-13). Simulator evidence only, never device evidence.
//
// R03-G09-10 T-R03G0910-018 (agent H): the helper block (launch and tile tap, first frame, panel reveal, buttons,
// presses, Commit, the solved reading, the screenshot) is the shared `PuzzlePanelUI` (lift D5, `PuzzlePanelUI.swift`)
// on this file's `panel`; the test method, the press plan, the panel identifiers, the waits and the failure texts are
// unchanged.
import Foundation
import XCTest

/// The interface test of Prism Symphony: opened with the premium fixture, first frame, ps-001 solved with buttons.
final class PrismSymphonyUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// The candidate opens with the premium entitlement, draws its first frame and solves ps-001 by its certified
    /// witness (prism 1 forward once, prism 2 forward twice, then Commit); the solved status appears.
    @MainActor
    func testPremiumCandidateOpensAndSolvesLevelOneWithPanelButtons() {
        let app = PS.open()
        let opening = PS.summary(app).lowercased()
        XCTAssertTrue(opening.contains(PS.levelOneName) || opening.contains("level 1"),
                      "the canvas names level ps-001: \(PS.summary(app))")
        XCTAssertFalse(PS.solvedShown(app), "a fresh ps-001 is not solved")
        for move in PS.levelOnePlan {
            XCTAssertTrue(PS.press(app, move), "\(move.what) is played once")
        }
        XCTAssertTrue(PS.commit(app),
                      "Commit solves ps-001: status '\(PS.statusText(app))', canvas '\(PS.summary(app))'")
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
        PS.attachScreenshot(app, named: "prism-symphony-ps-001-solved", to: self)
    }
}

/// Launch arguments, identifiers, the ps-001 witness and helpers of the Prism Symphony interface test. The namespace
/// `PS` is used by no other interface test.
enum PS {
    /// One certified move of ps-001: the button pressed and the words of the move.
    struct Move: Equatable {
        /// The panel name of the button pressed.
        let button: String
        /// The panel name of the reading the press moves (the prism's reading).
        let reading: String
        /// The words of the move, for failure messages.
        let what: String
    }

    /// The experience's id in the catalog.
    static let experienceID = "r03-g03.prism-symphony"
    /// A first start with erased data, the candidates available and the premium unlock owned.
    static let fresh = [VC.reset, VC.skipWelcome, "-vcCandidates", "-uitestEntitlement", "premium"]
    /// The level id of ps-001 as the summary names it.
    static let levelOneName = "ps-001"
    /// The panel name of Commit (`play.commit`).
    static let commitName = "ps.commit"
    /// The panel name of the status text.
    static let statusName = "ps.status"
    /// The guide sentence label (`PrismSymphonyGuideView`, prefix "ps").
    static let guideTextID = "ps.guide.text"
    /// The word the status shows once the level is solved (case-sensitive, so "unsolved" does not match).
    static let solvedWord = "Solved"
    /// The feedback sentence of a solved commit (`PrismSymphonyFeedback`'s `solvedSentence`).
    static let solvedSentence = "Every ring sounds its chord: solved."

    /// The panel name of prism `index`'s forward or back button (`prism.turn [index, +1]` or `[index, −1]`).
    static func prism(_ index: Int, plus: Bool) -> String { "ps.prism.\(index).\(plus ? "plus" : "minus")" }
    /// The panel name of prism `index`'s reading (its label and current transfer).
    static func prismReading(_ index: Int) -> String { "ps.prism.\(index)" }

    /// The certified witness of ps-001 (curriculum entry 0, `turns`, read 2026-12-04): `[prism, delta]` pairs, each
    /// one `prism.turn`. ps-001 (idea `oneChord`, budget 7, three prisms: 0 starts at index 0 of 4, 1 at index 2 of
    /// 4, 2 fixed) reaches the target [1, 0, 0]: prism 0 by +1 (0 → 1), prism 1 by +1 twice (2 → 3 → 0).
    /// Every delta is ±1, one button press each.
    static let levelOneWitness: [[Int]] = [[0, 1], [1, 1], [1, 1]]

    /// ps-001's certified presses, in the witness's order; Commit follows them.
    static let levelOnePlan: [Move] = plan(levelOneWitness)

    /// The presses of `witness` (`[prism, delta]` pairs): |delta| presses of the forward (delta > 0) or back button
    /// of that prism. A plain loop keeps the type checker fast.
    static func plan(_ witness: [[Int]]) -> [Move] {
        var moves: [Move] = []
        for (offset, move) in witness.enumerated() {
            let index = move[0]
            let delta = move[1]
            let button = prism(index, plus: delta > 0)
            let sign = delta > 0 ? "+1" : "\u{2212}1"
            for press in 0..<abs(delta) {
                let what = "move \(offset + 1) press \(press + 1): prism \(index + 1) by \(sign)"
                moves.append(Move(button: button, reading: prismReading(index), what: what))
            }
        }
        return moves
    }

    /// The panel of this test for the shared helper `PuzzlePanelUI` (D5): the Prism Symphony tile (the third premium
    /// tile, after the 50 free ones), Commit, the status, the guide sentence and the solved texts above.
    static let panel = PuzzlePanelUI.Panel(
        naming: .scaffold, prefix: "ps.", experienceID: experienceID, displayName: "Prism Symphony",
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

    /// Launches a fresh app, taps the Prism Symphony tile (closing a paywall that shows before the store answered) and
    /// waits for the first frame.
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
