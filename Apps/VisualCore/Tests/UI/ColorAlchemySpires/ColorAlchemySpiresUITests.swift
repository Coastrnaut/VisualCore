// ColorAlchemySpiresUITests — feature R03-G05-10 T-R03G0510-016 (agent K) (US1; FR-R03G0510-011), modelled on
// `HarmonicArchipelagoUITests` (R03-G04-10 T-R03G0410-016): Color Alchemy Spires (R03-G05), the premium candidate,
// played inside the one app. A fresh start (`-vcResetData`, `-vcSkipWelcome`) with `-vcCandidates` (DebugLaunch: the
// candidates' catalog entries become available and are registered) and `-uitestEntitlement premium`
// (EntitlementFixture: the fake store owns the premium unlock) shows the Color Alchemy Spires tile
// (`vc.tile.r03-g05.color-alchemy-spires`); tapping it opens the experience route. The tile is tapped rather than
// opened with `-openExperience`: the debug open runs right after `startStore()`, before the fake store's first answer,
// so a premium id could still read as locked there; a paywall that shows anyway is closed and the tile tapped again
// (at most 3 times).
//
// The first frame: the session canvas (`session.canvas`) exists, the preparation view is gone, no failure view shows
// and the canvas is labelled with the presenter's summary (not the bare id the host falls back to).
//
// Level cas-001 is solved with its certified witness, panel BUTTONS only (no segmented picker, no drag on the canvas,
// no timing): `Packages/ExperiencesRound03/ColorAlchemySpires/Core/Resources/ColorAlchemySpiresCurriculum.json`,
// entry 0 (`cas-001`, idea `oneBeam`, budget 5, a 2 × 3 grid of six plinths with start stacks
// [[1], [], [1], [0], [], [0]], tray of two kinds) certifies `moves` [[1, 0]] (`moveCount` 1) and `target`
// [[1], [0], [1], [0], [], [0]]: one move, cell 1 (row 1, column 2) gets a disc of kind 0. A move [cell, kind] with
// kind ≥ 0 is `SpireMove.place(cell:kind:)` (−1 would be a lift); `ColorAlchemySpiresReplay.actions(for:)` plays it
// as `spire.place [1, 0]` then `play.commit`, exactly the scenario `completion` of `scenario-manifest.json`
// (spire.place [1, 0], play.commit: `level-solved`). In the panel a place is three presses: the plinth picker button
// of cell 1 (`cas.plinth.1`), the kind picker button of kind 0 (`cas.kind.0`), then Place (`cas.place`, which sends
// `spire.place [c, k]` of the chosen pair). Then one press of Check (`cas.commit`, `play.commit`). A picker press
// counts when the choice line (`cas.picked`) changes; Place counts when cell 1's reading (`cas.cell.1`) changes, else
// the moves line (`cas.moves`), else the canvas summary; a lost tap is retried at most 3 times and never once the
// value moved, so no second disc is ever placed. Solved: the status (`cas.status`) contains "Solved" (the shared
// `PuzzleCoreParts.statusText` gives "Solved. " + the sentence), or the guide (`cas.guide.text`) or canvas summary
// shows the solved sentence ("Every beam arrives: solved.", `SpireGuideFeedback.solvedSentence`); a screenshot of the
// solved level is attached and kept.
//
// The panel's identifiers are the presenter's (`ColorAlchemySpiresPresenter`, prefix "cas." through the shared
// `PuzzlePanelScaffold`): header `cas.moves`, `cas.status`; the shared Check `cas.commit`; the cell readings
// `cas.cell.<c>`, plinth pickers `cas.plinth.<c>`, kind pickers `cas.kind.<k>`, the choice line `cas.picked`, Place
// `cas.place` and Lift `cas.lift`; the guide sentence `cas.guide.text`. Each is found either as the bare identifier or
// as the last part of a prefixed `….<name>` form, so either naming works. Short bounded waits; the test stays under
// 90 s apart from the launch. System accessibility audits wait for the device campaign (owner ruling of 2026-11-13).
// Simulator evidence only, never device evidence.
//
// R03-G09-10 T-R03G0910-018 (agent H): the helper block (launch and tile tap, first frame, panel reveal, buttons,
// presses, Check, the solved reading, the screenshot) is the shared `PuzzlePanelUI` (lift D5, `PuzzlePanelUI.swift`)
// on this file's `panel`; the test method, the press plan, the panel identifiers, the waits and the failure texts are
// unchanged.
import Foundation
import XCTest

/// The interface test of Color Alchemy Spires: opened with the premium fixture, first frame, cas-001 solved with
/// buttons.
final class ColorAlchemySpiresUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// The candidate opens with the premium entitlement, draws its first frame and solves cas-001 by its certified
    /// witness (choose plinth 1, choose kind 0, Place, then Check); the solved status appears.
    @MainActor
    func testPremiumCandidateOpensAndSolvesLevelOneWithPanelButtons() {
        let app = CAS.open()
        let opening = CAS.summary(app).lowercased()
        XCTAssertTrue(opening.contains(CAS.levelOneName) || opening.contains("level 1"),
                      "the canvas names level cas-001: \(CAS.summary(app))")
        XCTAssertFalse(CAS.solvedShown(app), "a fresh cas-001 is not solved")
        for press in CAS.levelOnePlan {
            XCTAssertTrue(CAS.press(app, press), "\(press.what) is played once")
        }
        XCTAssertTrue(CAS.commit(app),
                      "Check solves cas-001: status '\(CAS.statusText(app))', canvas '\(CAS.summary(app))'")
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
        CAS.attachScreenshot(app, named: "color-alchemy-spires-cas-001-solved", to: self)
    }
}

/// Launch arguments, identifiers, the cas-001 witness and helpers of the Color Alchemy Spires interface test. The
/// namespace `CAS` is used by no other interface test.
enum CAS {
    /// One panel press of the cas-001 plan: the button pressed, the reading it moves and the words of the press.
    struct Press: Equatable {
        /// The panel name of the button pressed.
        let button: String
        /// The panel name of the reading the press moves.
        let reading: String
        /// The words of the press, for failure messages.
        let what: String
    }

    /// The experience's id in the catalog.
    static let experienceID = "r03-g05.color-alchemy-spires"
    /// A first start with erased data, the candidates available and the premium unlock owned.
    static let fresh = [VC.reset, VC.skipWelcome, "-vcCandidates", "-uitestEntitlement", "premium"]
    /// The level id of cas-001 as the summary names it.
    static let levelOneName = "cas-001"
    /// The panel name of Check (`play.commit`, the shared row's "commit").
    static let commitName = "cas.commit"
    /// The panel name of the status text (the scaffold header's "status").
    static let statusName = "cas.status"
    /// The panel name of the moves line (the scaffold header's "moves"); a place spends a move.
    static let movesName = "cas.moves"
    /// The panel name of the choice line (the chosen plinth and kind, "Nothing chosen" at first).
    static let pickedName = "cas.picked"
    /// The panel name of Place (`spire.place [c, k]` of the chosen plinth and kind).
    static let placeName = "cas.place"
    /// The panel name of Lift (`spire.lift [c]` of the chosen plinth); cas-001's witness needs no lift.
    static let liftName = "cas.lift"
    /// The guide sentence label (`ColorAlchemySpiresGuideView`, prefix "cas").
    static let guideTextID = "cas.guide.text"
    /// The word the status shows once the level is solved (case-sensitive, so "unsolved" does not match).
    static let solvedWord = "Solved"
    /// The feedback sentence of a solved commit (`SpireGuideFeedback.solvedSentence`).
    static let solvedSentence = "Every beam arrives: solved."

    /// The panel name of the picker button of plinth `cell`.
    static func plinth(_ cell: Int) -> String { "cas.plinth.\(cell)" }
    /// The panel name of the picker button of tray kind `kind`.
    static func kind(_ kind: Int) -> String { "cas.kind.\(kind)" }
    /// The panel name of cell `cell`'s reading.
    static func cellReading(_ cell: Int) -> String { "cas.cell.\(cell)" }

    /// The certified witness of cas-001 (curriculum entry 0, `moves`, read 2026-12-05): `[cell, kind]` pairs, kind
    /// −1 a lift, else a place of that kind. cas-001 (idea `oneBeam`, budget 5, six plinths, start stacks
    /// [[1], [], [1], [0], [], [0]]) reaches the target [[1], [0], [1], [0], [], [0]] with one place: cell 1 gets
    /// kind 0. The same move as the manifest's `completion` scenario (`spire.place [1, 0]`, then `play.commit`).
    static let levelOneWitness: [[Int]] = [[1, 0]]

    /// cas-001's panel presses, in the witness's order; Check follows them.
    static let levelOnePlan: [Press] = plan(levelOneWitness)

    /// The presses of `witness` (`[cell, kind]` pairs): a place is the plinth picker, the kind picker, then Place; a
    /// lift is the plinth picker, then Lift. A plain loop keeps the type checker fast.
    static func plan(_ witness: [[Int]]) -> [Press] {
        var presses: [Press] = []
        for (offset, move) in witness.enumerated() {
            let cell = move[0]
            let chosen = move[1]
            let number = offset + 1
            presses.append(Press(button: plinth(cell), reading: pickedName,
                                 what: "move \(number): choose plinth \(cell)"))
            if chosen >= 0 {
                presses.append(Press(button: kind(chosen), reading: pickedName,
                                     what: "move \(number): choose kind \(chosen)"))
                presses.append(Press(button: placeName, reading: cellReading(cell),
                                     what: "move \(number): place kind \(chosen) on cell \(cell)"))
            } else {
                presses.append(Press(button: liftName, reading: cellReading(cell),
                                     what: "move \(number): lift from cell \(cell)"))
            }
        }
        return presses
    }

    /// The panel of this test for the shared helper `PuzzlePanelUI` (D5): the Color Alchemy Spires tile (the fifth
    /// premium tile, after the 50 free ones), Check, the status, the moves line, the guide sentence and the solved
    /// texts above.
    static let panel = PuzzlePanelUI.Panel(
        naming: .scaffold, prefix: "cas.", experienceID: experienceID, displayName: "Color Alchemy Spires",
        commitName: commitName, statusName: statusName, messageName: nil, movesName: movesName,
        guideTextID: guideTextID, solvedSentence: solvedSentence, solvedWord: solvedWord)

    /// The canvas summary (the presenter's description), or "".
    @MainActor
    static func summary(_ app: XCUIApplication) -> String { PuzzlePanelUI.summary(app) }

    /// The status text, or "".
    @MainActor
    static func statusText(_ app: XCUIApplication) -> String { PuzzlePanelUI.statusText(app, panel) }

    /// Whether the status says "Solved" or the solved sentence shows in the guide or the canvas summary.
    @MainActor
    static func solvedShown(_ app: XCUIApplication) -> Bool { PuzzlePanelUI.solvedShown(app, panel) }

    /// Launches a fresh app, taps the Color Alchemy Spires tile (closing a paywall that shows before the store
    /// answered) and waits for the first frame.
    @MainActor
    static func open(file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        PuzzlePanelUI.open(panel, arguments: fresh, file: file, line: line)
    }

    /// Plays one panel press: the button is tapped until its reading (or, without one, the moves line, else the canvas
    /// summary) moves, at most 3 taps and never once it moved; true when it moved.
    @MainActor
    static func press(_ app: XCUIApplication, _ press: Press, file: StaticString = #filePath,
                      line: UInt = #line) -> Bool {
        PuzzlePanelUI.press(app, panel, button: press.button, reading: press.reading,
                            what: press.what, file: file, line: line)
    }

    /// Taps Check until the level reads solved, at most 3 taps (a commit after the solve is refused and changes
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
