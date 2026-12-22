// GradientLocksmithUITests — feature R03-G06-10 T-R03G0610-016 (agent K) (US1; FR-R03G0610-011), modelled on
// `ColorAlchemySpiresUITests` (R03-G05-10 T-R03G0510-016): Gradient Locksmith (R03-G06), the premium candidate,
// played inside the one app. A fresh start (`-vcResetData`, `-vcSkipWelcome`) with `-vcCandidates` (DebugLaunch: the
// candidates' catalog entries become available and are registered) and `-uitestEntitlement premium`
// (EntitlementFixture: the fake store owns the premium unlock) shows the Gradient Locksmith tile
// (`vc.tile.r03-g06.gradient-locksmith`); tapping it opens the experience route. The tile is tapped rather than
// opened with `-openExperience`: the debug open runs right after `startStore()`, before the fake store's first answer,
// so a premium id could still read as locked there; a paywall that shows anyway is closed and the tile tapped again
// (at most 3 times).
//
// The first frame: the session canvas (`session.canvas`) exists, the preparation view is gone, no failure view shows
// and the canvas is labelled with the presenter's summary (not the bare id the host falls back to).
//
// Level gl-001 is solved with its certified witness, panel BUTTONS only (no segmented picker, no drag on the canvas,
// no timing): `Packages/ExperiencesRound03/GradientLocksmith/Core/Resources/GradientLocksmithCurriculum.json`,
// entry 0 (`gl-001`, idea `onePin`, budget 5, four sectors, wheel 0 fixed and wheel 1 free, one pin) certifies
// `turns` [[1, 1]] (`turnCount` 1) and `target` [0, 1]: one turn, wheel 1 one step to the right. A turn
// [wheel, step] is `lock.turn [w, s]`, exactly the scenario `completion` of `scenario-manifest.json`
// (lock.turn [1, 1], play.commit: `level-solved`). In the panel a turn is two presses: the wheel picker button of
// wheel 1 (`gl.choose.1`, "Choose Wheel 2"), then Turn right (`gl.turn-right`, which sends `lock.turn [w, 1]` of the
// chosen wheel; Turn left `gl.turn-left` sends −1). Then one press of Check (`gl.commit`, `play.commit`). A picker
// press counts when the choice line (`gl.picked`) changes; a turn counts when wheel 1's reading (`gl.wheel.1`)
// changes, else the moves line (`gl.moves`), else the canvas summary; a lost tap is retried at most 3 times and never
// once the value moved, so no second turn is ever made. Solved: the status (`gl.status`) contains "Solved" (the shared
// `PuzzleCoreParts.statusText` gives "Solved. " + the sentence), or the guide (`gl.guide.text`) or canvas summary
// shows the solved sentence ("Every pin holds: the lock opens.", `LockGuideFeedback.solvedSentence`); a screenshot of
// the solved level is attached and kept.
//
// The panel's identifiers are the presenter's (`GradientLocksmithPresenter`, prefix "gl." through the shared
// `PuzzlePanelScaffold`): header `gl.moves`, `gl.status`; the shared Check `gl.commit`; the wheel readings
// `gl.wheel.<w>`, wheel pickers `gl.choose.<w>`, the choice line `gl.picked`, Turn left `gl.turn-left` and Turn right
// `gl.turn-right`; the guide sentence `gl.guide.text`. Each is found either as the bare identifier or as the last part
// of a prefixed `….<name>` form, so either naming works. Short bounded waits; the test stays under 90 s apart from the
// launch. System accessibility audits wait for the device campaign (owner ruling of 2026-11-13). Simulator evidence
// only, never device evidence.
//
// R03-G09-10 T-R03G0910-018 (agent H): the helper block (launch and tile tap, first frame, panel reveal, buttons,
// presses, Check, the solved reading, the screenshot) is the shared `PuzzlePanelUI` (lift D5, `PuzzlePanelUI.swift`)
// on this file's `panel`; the test method, the press plan, the panel identifiers, the waits and the failure texts are
// unchanged.
import Foundation
import XCTest

/// The interface test of Gradient Locksmith: opened with the premium fixture, first frame, gl-001 solved with
/// buttons.
final class GradientLocksmithUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// The candidate opens with the premium entitlement, draws its first frame and solves gl-001 by its certified
    /// witness (choose wheel 2, Turn right, then Check); the solved status appears.
    @MainActor
    func testPremiumCandidateOpensAndSolvesLevelOneWithPanelButtons() {
        let app = GL.open()
        let opening = GL.summary(app).lowercased()
        XCTAssertTrue(opening.contains(GL.levelOneName) || opening.contains("level 1"),
                      "the canvas names level gl-001: \(GL.summary(app))")
        XCTAssertFalse(GL.solvedShown(app), "a fresh gl-001 is not solved")
        for press in GL.levelOnePlan {
            XCTAssertTrue(GL.press(app, press), "\(press.what) is played once")
        }
        XCTAssertTrue(GL.commit(app),
                      "Check solves gl-001: status '\(GL.statusText(app))', canvas '\(GL.summary(app))'")
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
        GL.attachScreenshot(app, named: "gradient-locksmith-gl-001-solved", to: self)
    }
}

/// Launch arguments, identifiers, the gl-001 witness and helpers of the Gradient Locksmith interface test. The
/// namespace `GL` is used by no other interface test.
enum GL {
    /// One panel press of the gl-001 plan: the button pressed, the reading it moves and the words of the press.
    struct Press: Equatable {
        /// The panel name of the button pressed.
        let button: String
        /// The panel name of the reading the press moves.
        let reading: String
        /// The words of the press, for failure messages.
        let what: String
    }

    /// The experience's id in the catalog.
    static let experienceID = "r03-g06.gradient-locksmith"
    /// A first start with erased data, the candidates available and the premium unlock owned.
    static let fresh = [VC.reset, VC.skipWelcome, "-vcCandidates", "-uitestEntitlement", "premium"]
    /// The level id of gl-001 as the summary names it.
    static let levelOneName = "gl-001"
    /// The panel name of Check (`play.commit`, the shared row's "commit").
    static let commitName = "gl.commit"
    /// The panel name of the status text (the scaffold header's "status").
    static let statusName = "gl.status"
    /// The panel name of the moves line (the scaffold header's "moves"); a turn spends a move.
    static let movesName = "gl.moves"
    /// The panel name of the choice line (the chosen wheel).
    static let pickedName = "gl.picked"
    /// The panel name of Turn right (`lock.turn [w, 1]` of the chosen wheel).
    static let turnRightName = "gl.turn-right"
    /// The panel name of Turn left (`lock.turn [w, -1]` of the chosen wheel); gl-001's witness needs no left turn.
    static let turnLeftName = "gl.turn-left"
    /// The guide sentence label (`GradientLocksmithGuideView`, prefix "gl").
    static let guideTextID = "gl.guide.text"
    /// The word the status shows once the level is solved (case-sensitive, so "unsolved" does not match).
    static let solvedWord = "Solved"
    /// The feedback sentence of a solved commit (`LockGuideFeedback.solvedSentence`).
    static let solvedSentence = "Every pin holds: the lock opens."

    /// The panel name of the picker button of wheel `wheel`.
    static func choose(_ wheel: Int) -> String { "gl.choose.\(wheel)" }
    /// The panel name of wheel `wheel`'s reading.
    static func wheelReading(_ wheel: Int) -> String { "gl.wheel.\(wheel)" }

    /// The certified witness of gl-001 (curriculum entry 0, `turns`, read 2026-12-06): `[wheel, step]` pairs, step
    /// +1 a right turn, −1 a left turn. gl-001 (idea `onePin`, budget 5, four sectors, wheel 0 fixed, wheel 1 free,
    /// one pin) reaches the target [0, 1] with one turn: wheel 1 one step right. The same move as the manifest's
    /// `completion` scenario (`lock.turn [1, 1]`, then `play.commit`).
    static let levelOneWitness: [[Int]] = [[1, 1]]

    /// gl-001's panel presses, in the witness's order; Check follows them.
    static let levelOnePlan: [Press] = plan(levelOneWitness)

    /// The presses of `witness` (`[wheel, step]` pairs): each turn is the wheel picker (skipped when the previous
    /// turn chose the same wheel), then Turn right (step +1) or Turn left (step −1). A plain loop keeps the type
    /// checker fast.
    static func plan(_ witness: [[Int]]) -> [Press] {
        var presses: [Press] = []
        var chosen: Int?
        for (offset, move) in witness.enumerated() {
            let wheel = move[0]
            let step = move[1]
            let number = offset + 1
            if chosen != wheel {
                presses.append(Press(button: choose(wheel), reading: pickedName,
                                     what: "move \(number): choose wheel \(wheel)"))
                chosen = wheel
            }
            let right = step > 0
            presses.append(Press(button: right ? turnRightName : turnLeftName, reading: wheelReading(wheel),
                                 what: "move \(number): turn wheel \(wheel) \(right ? "right" : "left")"))
        }
        return presses
    }

    /// The panel of this test for the shared helper `PuzzlePanelUI` (D5): the Gradient Locksmith tile (the sixth
    /// premium tile, after the 50 free ones), Check, the status, the moves line, the guide sentence and the solved
    /// texts above.
    static let panel = PuzzlePanelUI.Panel(
        naming: .scaffold, prefix: "gl.", experienceID: experienceID, displayName: "Gradient Locksmith",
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

    /// Launches a fresh app, taps the Gradient Locksmith tile (closing a paywall that shows before the store answered)
    /// and waits for the first frame.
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
