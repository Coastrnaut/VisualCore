// PolarWaveglassUITests — feature R03-G09-10 T-R03G0910-033 (agent H) (US1; FR-R03G0910-011; research R8), modelled
// on `PhasePrismUITests` (R03-G08-10 T-R03G0810-027) and written on the shared panel helper `PuzzlePanelUI` (lift D5,
// T-R03G0910-017): Polar Waveglass (R03-G09), the premium candidate, played inside the one app. A fresh start
// (`-vcResetData`, `-vcSkipWelcome`) with `-vcCandidates` (DebugLaunch: the candidates' catalog entries become
// available and are registered) and `-uitestEntitlement premium` (EntitlementFixture: the fake store owns the premium
// unlock) shows the Polar Waveglass tile (`vc.tile.r03-g09.polar-waveglass`); tapping it opens the experience route.
// The tile is tapped rather than opened with `-openExperience`: the debug open runs right after `startStore()`,
// before the fake store's first answer, so a premium id could still read as locked there; a paywall that shows anyway
// is closed and the tile tapped again (at most 3 times).
//
// The first frame: the session canvas (`session.canvas`) exists, the preparation view is gone, no failure view shows
// and the canvas is labelled with the presenter's summary (not the bare id the host falls back to). The frame probes
// themselves are read by the presenter tests and the verification runner; the interface sees their effect here.
//
// Level pw-001 is solved with its certified witness, panel BUTTONS only (no segmented picker, no drag on the canvas,
// no timing): `Packages/ExperiencesRound03/PolarWaveglass/Core/Resources/PolarWaveglassCurriculum.json`, entry 0
// (`pw-001`, idea `twistDial`, budget 6, one lens with fixed petals [1] and amplitude [2] and an adjustable twist at 2,
// one gate at spoke 0) certifies `moves` [["lens0.twist", −1], ["lens0.twist", −1]]: lens 0's twist dial two steps
// back (twist 2 to the one solving twist 0). A move is `polar.<dial> [lens, ±1]` for the dials petals, amplitude and
// twist, as the scenario `completion` of `scenario-manifest.json` plays it (`polar.twist [0, −1]` twice, then
// `play.commit`: `level-solved`). In the panel a move is the lens picker (`pw.choose-lens.0`, "Choose Lens 1") and
// the dial picker (`pw.choose-dial.twist`), each skipped when the previous move chose the same lens or dial, then a
// step button (`pw.step-minus` back, `pw.step-plus` forward) that sends `polar.<dial> [lens, ±1]` of the chosen lens
// and dial. Then one press of Check (`pw.commit`, `play.commit`). A picker press counts when the choice line
// (`pw.picked`) changes; a step counts when the lens's reading (`pw.lens.<i>`) changes, else the moves line
// (`pw.moves`), else the canvas summary; a lost tap is retried at most 3 times and never once the value moved, so no
// second step is ever made. Solved: the status (`pw.status`) contains "Solved" (the shared
// `PuzzleCoreParts.statusText` gives "Solved. " + the sentence), or the message line (`pw.message`), the guide
// (`pw.guide.text`) or the canvas summary shows the solved sentence ("Every gate holds a crest and every shard is
// clear: the iris blooms.", `PolarGuideFeedback.solvedSentence`); a screenshot of the solved level is attached and
// kept.
//
// The panel's identifiers are the presenter's (`PolarWaveglassPresenter`, prefix "pw." through the shared
// `PuzzlePanelScaffold`; contracts/api.md): header `pw.moves`, `pw.status`, `pw.message`; the shared Check
// `pw.commit`; the lens readings `pw.lens.<i>`, lens pickers `pw.choose-lens.<i>`, dial pickers
// `pw.choose-dial.<petals|amplitude|twist>`, the choice line `pw.picked`, `pw.step-minus`, `pw.step-plus`; the guide
// sentence `pw.guide.text`. Each is found either as the bare identifier or as the last part of a prefixed
// `….<name>` form, so either naming works. Short bounded waits; the test stays under 90 s apart from the launch.
// System accessibility audits wait for the device campaign (owner ruling of 2026-11-13). Simulator evidence only,
// never device evidence.
import Foundation
import XCTest

/// The interface test of Polar Waveglass: opened with the premium fixture, first frame, pw-001 solved with buttons.
final class PolarWaveglassUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// The candidate opens with the premium entitlement, draws its first frame and solves pw-001 by its certified
    /// witness (choose lens 1, choose the twist dial, Step back twice, then Check); the solved status appears.
    @MainActor
    func testPremiumCandidateOpensAndSolvesLevelOneWithPanelButtons() {
        let app = PWave.open()
        let opening = PWave.summary(app).lowercased()
        XCTAssertTrue(opening.contains(PWave.levelOneName) || opening.contains("level 1"),
                      "the canvas names level pw-001: \(PWave.summary(app))")
        XCTAssertFalse(PWave.solvedShown(app), "a fresh pw-001 is not solved")
        for press in PWave.levelOnePlan {
            XCTAssertTrue(PWave.press(app, press), "\(press.what) is played once")
        }
        XCTAssertTrue(PWave.commit(app),
                      "Check solves pw-001: status '\(PWave.statusText(app))', canvas '\(PWave.summary(app))'")
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
        PWave.attachScreenshot(app, named: "polar-waveglass-pw-001-solved", to: self)
    }
}

/// Launch arguments, identifiers, the pw-001 witness and the panel of the Polar Waveglass interface test. The
/// namespace `PWave` is used by no other interface test (`PW` and `PP` are left alone).
enum PWave {
    /// One panel press of the pw-001 plan: the button pressed, the reading it moves and the words of the press.
    struct Press: Equatable {
        /// The panel name of the button pressed.
        let button: String
        /// The panel name of the reading the press moves.
        let reading: String
        /// The words of the press, for failure messages.
        let what: String
    }

    /// One certified move: the lens, its dial (`petals`, `amplitude` or `twist`) and the direction (+1 forward,
    /// −1 back).
    struct Move: Equatable {
        /// The lens index.
        let lens: Int
        /// The dial's name, as the dial picker and the witness name it.
        let dial: String
        /// The direction: +1 forward, −1 back.
        let direction: Int
    }

    /// The experience's id in the catalog.
    static let experienceID = "r03-g09.polar-waveglass"
    /// A first start with erased data, the candidates available and the premium unlock owned.
    static let fresh = [VC.reset, VC.skipWelcome, "-vcCandidates", "-uitestEntitlement", "premium"]
    /// The level id of pw-001 as the summary names it.
    static let levelOneName = "pw-001"
    /// The panel name of Check (`play.commit`, the shared row's "commit").
    static let commitName = "pw.commit"
    /// The panel name of the status text (the scaffold header's "status").
    static let statusName = "pw.status"
    /// The panel name of the message line (the scaffold header's "message").
    static let messageName = "pw.message"
    /// The panel name of the moves line (the scaffold header's "moves"); a step spends a move.
    static let movesName = "pw.moves"
    /// The panel name of the choice line (the chosen lens and dial).
    static let pickedName = "pw.picked"
    /// The panel name of Step forward (`polar.<dial> [lens, 1]` of the chosen lens and dial); pw-001 needs none.
    static let stepPlusName = "pw.step-plus"
    /// The panel name of Step back (`polar.<dial> [lens, -1]` of the chosen lens and dial).
    static let stepMinusName = "pw.step-minus"
    /// The guide sentence label (`PolarWaveglassGuideView`, prefix "pw").
    static let guideTextID = "pw.guide.text"
    /// The word the status shows once the level is solved (case-sensitive, so "unsolved" does not match).
    static let solvedWord = "Solved"
    /// The feedback sentence of a solved commit (`PolarGuideFeedback.solvedSentence`).
    static let solvedSentence = "Every gate holds a crest and every shard is clear: the iris blooms."

    /// The panel name of the picker button of lens `lens` (labelled "Choose Lens <lens + 1>").
    static func chooseLens(_ lens: Int) -> String { "pw.choose-lens.\(lens)" }
    /// The panel name of the picker button of the dial `dial` (`petals`, `amplitude` or `twist`).
    static func chooseDial(_ dial: String) -> String { "pw.choose-dial.\(dial)" }
    /// The panel name of lens `lens`'s reading.
    static func lensReading(_ lens: Int) -> String { "pw.lens.\(lens)" }

    /// The certified witness of pw-001 (curriculum entry 0, `moves`, read 2026-12-22): [["lens0.twist", −1],
    /// ["lens0.twist", −1]], lens 0's twist two steps back (twist 2 to the solving twist 0). The same moves as the
    /// manifest's `completion` scenario (`polar.twist [0, −1]` twice, then `play.commit`).
    static let levelOneWitness: [Move] = [
        Move(lens: 0, dial: "twist", direction: -1),
        Move(lens: 0, dial: "twist", direction: -1),
    ]

    /// pw-001's panel presses, in the witness's order; Check follows them.
    static let levelOnePlan: [Press] = plan(levelOneWitness)

    /// The presses of `witness`: each move is its lens picker (skipped when the previous move chose the same lens),
    /// its dial picker (skipped when the previous move chose the same dial), then Step forward (+1) or Step back
    /// (−1). A plain loop keeps the type checker fast.
    static func plan(_ witness: [Move]) -> [Press] {
        var presses: [Press] = []
        var chosenLens: Int?
        var chosenDial: String?
        for (offset, move) in witness.enumerated() {
            let number = offset + 1
            if chosenLens != move.lens {
                presses.append(Press(button: chooseLens(move.lens), reading: pickedName,
                                     what: "move \(number): choose lens \(move.lens)"))
                chosenLens = move.lens
            }
            if chosenDial != move.dial {
                presses.append(Press(button: chooseDial(move.dial), reading: pickedName,
                                     what: "move \(number): choose dial \(move.dial)"))
                chosenDial = move.dial
            }
            let forward = move.direction > 0
            let way = forward ? "forward" : "back"
            presses.append(Press(button: forward ? stepPlusName : stepMinusName, reading: lensReading(move.lens),
                                 what: "move \(number): lens \(move.lens) \(move.dial) \(way)"))
        }
        return presses
    }

    /// The panel of this test for the shared helper `PuzzlePanelUI` (D5): the Polar Waveglass tile (the ninth
    /// premium tile, after the 50 free ones and the eight round-three games before it), Check, the status, the
    /// message line, the moves line, the guide sentence and the solved texts above.
    static let panel = PuzzlePanelUI.Panel(
        naming: .scaffold, prefix: "pw.", experienceID: experienceID, displayName: "Polar Waveglass",
        commitName: commitName, statusName: statusName, messageName: messageName, movesName: movesName,
        guideTextID: guideTextID, solvedSentence: solvedSentence, solvedWord: solvedWord)

    /// The canvas summary (the presenter's description), or "".
    @MainActor
    static func summary(_ app: XCUIApplication) -> String { PuzzlePanelUI.summary(app) }

    /// The status text, or "".
    @MainActor
    static func statusText(_ app: XCUIApplication) -> String { PuzzlePanelUI.statusText(app, panel) }

    /// Whether the status says "Solved" or the solved sentence shows in the message line, the guide or the canvas
    /// summary.
    @MainActor
    static func solvedShown(_ app: XCUIApplication) -> Bool { PuzzlePanelUI.solvedShown(app, panel) }

    /// Launches a fresh app, taps the Polar Waveglass tile (closing a paywall that shows before the store answered)
    /// and waits for the first frame.
    @MainActor
    static func open(file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        PuzzlePanelUI.open(panel, arguments: fresh, file: file, line: line)
    }

    /// Plays one panel press: the button is tapped until its reading (or, without one, the moves line, else the
    /// canvas summary) moves, at most 3 taps and never once it moved; true when it moved.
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
