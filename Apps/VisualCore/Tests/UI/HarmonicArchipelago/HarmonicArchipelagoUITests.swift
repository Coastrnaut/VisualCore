// HarmonicArchipelagoUITests — feature R03-G04-10 T-R03G0410-016 (agent N) (US1; FR-R03G0410-011), modelled on
// `PrismSymphonyUITests` (R03-G03-10 T-R03G0310-014): Harmonic Archipelago (R03-G04), the premium candidate, played
// inside the one app. A fresh start (`-vcResetData`, `-vcSkipWelcome`) with `-vcCandidates` (DebugLaunch: the
// candidates' catalog entries become available and are registered) and `-uitestEntitlement premium`
// (EntitlementFixture: the fake store owns the premium unlock) shows the Harmonic Archipelago tile
// (`vc.tile.r03-g04.harmonic-archipelago`); tapping it opens the experience route. The tile is tapped rather than
// opened with `-openExperience`: the debug open runs right after `startStore()`, before the fake store's first answer,
// so a premium id could still read as locked there; a paywall that shows anyway is closed and the tile tapped again
// (at most 3 times).
//
// The first frame: the session canvas (`session.canvas`) exists, the preparation view is gone, no failure view shows
// and the canvas is labelled with the presenter's summary (not the bare id the host falls back to).
//
// Level ha-001 is solved with its certified witness, panel BUTTONS only (no segmented picker, no drag on the canvas,
// no timing): `Packages/ExperiencesRound03/HarmonicArchipelago/Core/Resources/HarmonicArchipelagoCurriculum.json`,
// entry 0 (`ha-001`, idea `oneBridge`, budget 7, two islands: island 0 modes [1, 2, 3] from mode index 0, 4 phase
// steps from step 0; island 1 fixed, one mode and one step; target modes [1, 0], steps [2, 0]) certifies `tunes`
// [[0, 0, 1], [0, 1, 1], [0, 1, 1]] (`tuneCount` 3, `fewestMoves` 2). A tune [island, phase, by] is
// `island.tuneMode [island, by]` (phase 0) or `island.tunePhase [island, by]` (phase 1), as
// `HarmonicArchipelagoReplay.tuneActions(for:)` plays it and as the scenario `completion` of
// `scenario-manifest.json` lists it (tuneMode [0, 1], tunePhase [0, 1] twice, then play.commit: `level-solved`). Each
// is one press of that island's mode or phase forward button (`ha.island.<i>.mode.plus`, `ha.island.<i>.phase.plus`):
// island 0's mode forward once, then island 0's phase forward twice. Then one press of Check (`ha.commit`,
// `play.commit`). A tap counts only when the island's reading (`ha.island.<i>`, when the panel has one), else the
// moves line (`ha.moves`), else the canvas summary moves; a lost tap is retried at most 3 times and never once the
// value moved, so no second tune is ever made. Solved: the status (`ha.status`) label contains "Solved", or the guide
// (`ha.guide.text`) or canvas summary shows the solved sentence ("Every bridge holds: solved."); a screenshot of the
// solved level is attached and kept.
//
// The panel's identifiers are assumed from the presenter's design (research R7: `PuzzlePanelScaffold` with prefix
// "ha." and island rows mode − / +, phase − / +; written in parallel), the "ha." twins of Prism Symphony's "ps."
// identifiers: the shared rows of `PuzzlePanelCommand.sharedRows` (`ha.commit` for Check), the scaffold header
// (`ha.moves`, `ha.status`), the island buttons `ha.island.<i>.mode.minus|plus` and `ha.island.<i>.phase.minus|plus`
// and the optional reading `ha.island.<i>`. Each is found either as the bare identifier or as the last part of the
// port's `experience.r03-g04.harmonic-archipelago.<name>` form, so either naming works. Short bounded waits; the test
// stays under 90 s apart from the launch. System accessibility audits wait for the device campaign (owner ruling of
// 2026-11-13). Simulator evidence only, never device evidence.
//
// R03-G09-10 T-R03G0910-018 (agent H): the helper block (launch and tile tap, first frame, panel reveal, buttons,
// presses, Check, the solved reading, the screenshot) is the shared `PuzzlePanelUI` (lift D5, `PuzzlePanelUI.swift`)
// on this file's `panel`; the test method, the press plan, the panel identifiers, the waits and the failure texts are
// unchanged.
import Foundation
import XCTest

/// The interface test of Harmonic Archipelago: opened with the premium fixture, first frame, ha-001 solved with
/// buttons.
final class HarmonicArchipelagoUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// The candidate opens with the premium entitlement, draws its first frame and solves ha-001 by its certified
    /// witness (island 1's mode forward once, its phase forward twice, then Check); the solved status appears.
    @MainActor
    func testPremiumCandidateOpensAndSolvesLevelOneWithPanelButtons() {
        let app = HA.open()
        let opening = HA.summary(app).lowercased()
        XCTAssertTrue(opening.contains(HA.levelOneName) || opening.contains("level 1"),
                      "the canvas names level ha-001: \(HA.summary(app))")
        XCTAssertFalse(HA.solvedShown(app), "a fresh ha-001 is not solved")
        for move in HA.levelOnePlan {
            XCTAssertTrue(HA.press(app, move), "\(move.what) is played once")
        }
        XCTAssertTrue(HA.commit(app),
                      "Check solves ha-001: status '\(HA.statusText(app))', canvas '\(HA.summary(app))'")
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
        HA.attachScreenshot(app, named: "harmonic-archipelago-ha-001-solved", to: self)
    }
}

/// Launch arguments, identifiers, the ha-001 witness and helpers of the Harmonic Archipelago interface test. The
/// namespace `HA` is used by no other interface test.
enum HA {
    /// One certified press of ha-001: the button pressed and the words of the press.
    struct Move: Equatable {
        /// The panel name of the button pressed.
        let button: String
        /// The panel name of the reading the press moves (the island's reading).
        let reading: String
        /// The words of the press, for failure messages.
        let what: String
    }

    /// The experience's id in the catalog.
    static let experienceID = "r03-g04.harmonic-archipelago"
    /// A first start with erased data, the candidates available and the premium unlock owned.
    static let fresh = [VC.reset, VC.skipWelcome, "-vcCandidates", "-uitestEntitlement", "premium"]
    /// The level id of ha-001 as the summary names it.
    static let levelOneName = "ha-001"
    /// The panel name of Check (`play.commit`, the shared row's "commit").
    static let commitName = "ha.commit"
    /// The panel name of the status text (the scaffold header's "status").
    static let statusName = "ha.status"
    /// The panel name of the moves line (the scaffold header's "moves"); a tune spends a move.
    static let movesName = "ha.moves"
    /// The guide sentence label (`HarmonicArchipelagoGuideView`, prefix "ha").
    static let guideTextID = "ha.guide.text"
    /// The word the status shows once the level is solved (case-sensitive, so "unsolved" does not match).
    static let solvedWord = "Solved"
    /// The feedback sentence of a solved commit (`ArchipelagoGuideFeedback`'s `solvedSentence`).
    static let solvedSentence = "Every bridge holds: solved."

    /// The panel name of island `index`'s mode (`phase` false) or phase forward or back button
    /// (`island.tuneMode` or `island.tunePhase` [index, +1] or [index, −1]).
    static func island(_ index: Int, phase: Bool, plus: Bool) -> String {
        "ha.island.\(index).\(phase ? "phase" : "mode").\(plus ? "plus" : "minus")"
    }
    /// The panel name of island `index`'s reading (its label, mode and phase).
    static func islandReading(_ index: Int) -> String { "ha.island.\(index)" }

    /// The certified witness of ha-001 (curriculum entry 0, `tunes`, read 2026-12-04): `[island, phase, by]` triples,
    /// each one tune (phase 0: `island.tuneMode`, phase 1: `island.tunePhase`). ha-001 (idea `oneBridge`, budget 7,
    /// island 0 with modes [1, 2, 3] from index 0 and 4 phase steps from step 0, island 1 fixed) reaches the target
    /// modes [1, 0], steps [2, 0]: island 0's mode by +1 (0 → 1), its phase by +1 twice (0 → 1 → 2). Every `by` is
    /// ±1, one button press each. The same moves as the manifest's `completion` scenario.
    static let levelOneWitness: [[Int]] = [[0, 0, 1], [0, 1, 1], [0, 1, 1]]

    /// ha-001's certified presses, in the witness's order; Check follows them.
    static let levelOnePlan: [Move] = plan(levelOneWitness)

    /// The presses of `witness` (`[island, phase, by]` triples): |by| presses of the forward (by > 0) or back button
    /// of that island's mode (phase 0) or phase (phase 1). A plain loop keeps the type checker fast.
    static func plan(_ witness: [[Int]]) -> [Move] {
        var moves: [Move] = []
        for (offset, tune) in witness.enumerated() {
            let index = tune[0]
            let phase = tune[1] != 0
            let by = tune[2]
            let button = island(index, phase: phase, plus: by > 0)
            let sign = by > 0 ? "+1" : "\u{2212}1"
            let part = phase ? "phase" : "mode"
            for press in 0..<abs(by) {
                let what = "tune \(offset + 1) press \(press + 1): island \(index + 1) \(part) by \(sign)"
                moves.append(Move(button: button, reading: islandReading(index), what: what))
            }
        }
        return moves
    }

    /// The panel of this test for the shared helper `PuzzlePanelUI` (D5): the Harmonic Archipelago tile (the fourth
    /// premium tile, after the 50 free ones), Check, the status, the moves line, the guide sentence and the solved
    /// texts above.
    static let panel = PuzzlePanelUI.Panel(
        naming: .scaffold, prefix: "ha.", experienceID: experienceID, displayName: "Harmonic Archipelago",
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

    /// Launches a fresh app, taps the Harmonic Archipelago tile (closing a paywall that shows before the store
    /// answered) and waits for the first frame.
    @MainActor
    static func open(file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        PuzzlePanelUI.open(panel, arguments: fresh, file: file, line: line)
    }

    /// Plays one certified press: the button is tapped until its reading (or, without one, the moves line, else the
    /// canvas summary) moves, at most 3 taps and never once it moved; true when it moved.
    @MainActor
    static func press(_ app: XCUIApplication, _ move: Move, file: StaticString = #filePath,
                      line: UInt = #line) -> Bool {
        PuzzlePanelUI.press(app, panel, button: move.button, reading: move.reading,
                            what: move.what, file: file, line: line)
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
