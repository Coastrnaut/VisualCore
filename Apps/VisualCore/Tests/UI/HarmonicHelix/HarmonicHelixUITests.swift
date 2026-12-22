// HarmonicHelixUITests — feature R03-G01-10 T-R03G0110-013 (agent G) (US1; FR-R03G0110-011; research R7), modelled
// on feature 549 (`STSPlayUITests`, `STSSupport`): Harmonic Helix (R03-G01), a premium candidate, played inside the one
// app. A fresh start (`-vcResetData`, `-vcSkipWelcome`) with `-vcCandidates` (DebugLaunch: the candidates' catalog
// entries become available and are registered) and `-uitestEntitlement premium` (EntitlementFixture: the fake store
// owns the premium unlock) shows the Harmonic Helix tile (`vc.tile.r03-g01.harmonic-helix`); tapping it opens the
// experience route. The tile is tapped rather than opened with `-openExperience`: the debug open runs right after
// `startStore()`, before the fake store's first answer, so a premium id could still read as locked there; a paywall
// that shows anyway is closed and the tile tapped again (at most 3 times).
//
// The first frame: the session canvas (`session.canvas`) exists, the preparation view is gone, no failure view shows
// and the canvas is labelled with the presenter's summary (not the bare id the host falls back to).
//
// Level hh-001 is solved with its certified witness, panel BUTTONS only (no segmented picker, no drag on the canvas,
// no timing): `Packages/ExperiencesRound03/HarmonicHelix/Core/Resources/HarmonicHelixCurriculum.json`, entry 0
// (`hh-001`, idea `oneDial`, budget 7, one dial: axis x, start step 8 of 0 … 15, target [5]) certifies `turns`
// [[0, −1], [0, −1], [0, −1]] (`moves` 3). Each turn is one press of dial 1's minus stepper (`dial-0-minus`,
// `dial.turn [0, −1]`), whose reading (`dial-0`) moves "step 9 of 16" → "step 8 of 16" → "step 7 of 16" →
// "step 6 of 16" (the 1-based "step s + 1 of n" of `HarmonicHelixInteraction.controls(state:)`); then one press of
// Commit (`commit`, `play.commit`, free). A tap counts only when the reading (or, without one, the canvas summary)
// moves; a lost tap is retried at most 3 times and never once the value moved, so no second turn is ever made. The
// solved text is the guide's feedback sentence (`hh.guide.text`, `HelixFeedback.solvedSentence`, "Every spiral threads
// its rings: solved."); a screenshot of the solved level is attached and kept.
//
// The panel's identifiers are `port.identifier(name)`, that is `experience.r03-g01.harmonic-helix.<name>`, as every
// experience of the one app; the names `dial-0-minus`, `dial-0` and `commit` are pinned in `HH` for the presenter's
// `makeControls` (T-R03G0110-008) and must match it. The guide view's own identifiers (`hh.guide.*`) are fixed in
// `HarmonicHelixGuideView`. Short bounded waits; the test stays under 90 s apart from the launch. System accessibility
// audits wait for the device campaign (owner ruling of 2026-11-13). Simulator evidence only, never device evidence.
//
// R03-G09-10 T-R03G0910-018 (agent H): the helper block (launch and tile tap, first frame, panel reveal, buttons,
// presses, Commit, the solved reading, the screenshot) is the shared `PuzzlePanelUI` (lift D5, `PuzzlePanelUI.swift`)
// on this file's `panel`; the test method, the press plan, the panel identifiers, the waits and the failure texts are
// unchanged.
import Foundation
import XCTest

/// The interface test of Harmonic Helix: opened with the premium fixture, first frame, hh-001 solved with buttons.
final class HarmonicHelixUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// The candidate opens with the premium entitlement, draws its first frame and solves hh-001 by its certified
    /// witness (three presses of dial 1's minus stepper, then Commit); the solved sentence appears.
    @MainActor
    func testPremiumCandidateOpensAndSolvesLevelOneWithPanelButtons() {
        let app = HH.open()
        let opening = HH.summary(app).lowercased()
        XCTAssertTrue(opening.contains(HH.levelOneName) || opening.contains("level 1"),
                      "the canvas names level hh-001: \(HH.summary(app))")
        XCTAssertFalse(HH.solvedShown(app), "a fresh hh-001 is not solved")
        for move in HH.levelOnePlan {
            XCTAssertTrue(HH.turn(app, move), "\(move.what) is played once")
        }
        XCTAssertTrue(HH.commit(app),
                      "Commit solves hh-001: guide '\(HH.guideText(app))', canvas '\(HH.summary(app))'")
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
        HH.attachScreenshot(app, named: "harmonic-helix-hh-001-solved", to: self)
    }
}

/// Launch arguments, identifiers, the hh-001 witness and helpers of the Harmonic Helix interface test. The namespace
/// `HH` is used by no other interface test (`HB` is Harmonic Bridges', `HC` Hue Compass').
enum HH {
    /// One certified turn of hh-001: the button pressed and the dial reading before and after the press.
    struct Move: Equatable {
        /// The name of the button pressed.
        let button: String
        /// The dial reading before the press.
        let before: String
        /// The dial reading after the press.
        let after: String
        /// The words of the move, for failure messages.
        let what: String
    }

    /// The experience's id in the catalog.
    static let experienceID = "r03-g01.harmonic-helix"
    /// The prefix of every identifier of the experience's panel controls (`ExperienceActionPort.identifier`).
    static let prefix = "experience.r03-g01.harmonic-helix."
    /// A first start with erased data, the candidates available and the premium unlock owned.
    static let fresh = [VC.reset, VC.skipWelcome, "-vcCandidates", "-uitestEntitlement", "premium"]
    /// The level id of hh-001 as the summary names it.
    static let levelOneName = "hh-001"
    /// The panel name of dial 1's minus stepper (`dial.turn [0, −1]`).
    static let dialOneMinus = "dial-0-minus"
    /// The panel name of dial 1's reading ("step s of n").
    static let dialOneReading = "dial-0"
    /// The panel name of Commit (`play.commit`).
    static let commitName = "commit"
    /// The guide sentence label (`HarmonicHelixGuideView`).
    static let guideTextID = "hh.guide.text"
    /// The feedback sentence of a solved commit (`HelixFeedback.solvedSentence`).
    static let solvedSentence = "Every spiral threads its rings: solved."

    // hh-001's certified witness (curriculum entry 0, read 2026-12-03): dial 0 starts at step 8 of 16 steps and is
    // turned −1 three times to the target step 5; readings are 1-based.
    /// hh-001's certified turns, in the witness's order; Commit follows them.
    static let levelOnePlan: [Move] = [
        Move(button: dialOneMinus, before: "step 9 of 16", after: "step 8 of 16", what: "turn 1 of dial 1 by −1"),
        Move(button: dialOneMinus, before: "step 8 of 16", after: "step 7 of 16", what: "turn 2 of dial 1 by −1"),
        Move(button: dialOneMinus, before: "step 7 of 16", after: "step 6 of 16", what: "turn 3 of dial 1 by −1"),
    ]

    /// The panel of this test for the shared helper `PuzzlePanelUI` (D5): the Harmonic Helix tile (the first premium
    /// tile, after the 50 free ones), Commit, the guide sentence and the solved texts above.
    static let panel = PuzzlePanelUI.Panel(
        naming: .port, prefix: prefix, experienceID: experienceID, displayName: "Harmonic Helix",
        commitName: commitName, statusName: nil, messageName: nil, movesName: nil, guideTextID: guideTextID,
        solvedSentence: solvedSentence)

    /// The canvas summary (the presenter's description), or "".
    @MainActor
    static func summary(_ app: XCUIApplication) -> String { PuzzlePanelUI.summary(app) }

    /// The guide sentence, or "".
    @MainActor
    static func guideText(_ app: XCUIApplication) -> String { PuzzlePanelUI.guideText(app, panel) }

    /// Whether the solved sentence shows in the guide or the canvas summary.
    @MainActor
    static func solvedShown(_ app: XCUIApplication) -> Bool { PuzzlePanelUI.solvedShown(app, panel) }

    /// Launches a fresh app, taps the Harmonic Helix tile (closing a paywall that shows before the store answered) and
    /// waits for the first frame.
    @MainActor
    static func open(file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        PuzzlePanelUI.open(panel, arguments: fresh, file: file, line: line)
    }

    /// Plays one certified turn: the dial reading must read `move.before`; the button is tapped until the reading
    /// (or, without a reading, the canvas summary) moves, at most 3 taps and never once it moved; the turn
    /// counts when the reading then reads `move.after`.
    @MainActor
    static func turn(_ app: XCUIApplication, _ move: Move, file: StaticString = #filePath,
                     line: UInt = #line) -> Bool {
        guard let target = PuzzlePanelUI.button(app, panel, move.button, file: file, line: line) else { return false }
        let dial = PuzzlePanelUI.control(app, panel, dialOneReading)
        let watched: () -> String = { dial.exists ? PuzzlePanelUI.reading(dial) : PuzzlePanelUI.summary(app) }
        if dial.exists {
            XCTAssertEqual(PuzzlePanelUI.reading(dial), move.before, "dial 1 reads \(move.before) before \(move.what)",
                           file: file, line: line)
        }
        let before = watched()
        let (moved, taps) = PuzzlePanelUI.tap(target) { watched() != before }
        guard moved else {
            XCTFail("\(move.what) (\(move.button)) moved nothing in \(taps) taps", file: file, line: line)
            return false
        }
        guard dial.exists else { return true }
        _ = PuzzlePanelUI.wait { PuzzlePanelUI.reading(dial) == move.after }
        XCTAssertEqual(PuzzlePanelUI.reading(dial), move.after,
                       "\(move.what) moves dial 1 to \(move.after) in \(taps) taps", file: file, line: line)
        return PuzzlePanelUI.reading(dial) == move.after
    }

    /// Taps Commit until the solved sentence shows, at most 3 taps (a commit after the solve is refused and changes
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
