// PhasePrismUITests — feature R03-G08-10 T-R03G0810-027 (agent K) (US1; FR-R03G0810-011; research R8), modelled on
// `BesselFountainUITests` (R03-G07-10 T-R03G0710-014): Phase Prism (R03-G08), the premium candidate, played inside
// the one app. A fresh start (`-vcResetData`, `-vcSkipWelcome`) with `-vcCandidates` (DebugLaunch: the candidates'
// catalog entries become available and are registered) and `-uitestEntitlement premium` (EntitlementFixture: the fake
// store owns the premium unlock) shows the Phase Prism tile (`vc.tile.r03-g08.phase-prism`); tapping it opens the
// experience route. The tile is tapped rather than opened with `-openExperience`: the debug open runs right after
// `startStore()`, before the fake store's first answer, so a premium id could still read as locked there; a paywall
// that shows anyway is closed and the tile tapped again (at most 3 times).
//
// The first frame: the session canvas (`session.canvas`) exists, the preparation view is gone, no failure view shows
// and the canvas is labelled with the presenter's summary (not the bare id the host falls back to). The frame probes
// themselves are read by the presenter tests and the verification runner; the interface sees their effect here.
//
// Level pp-001 is solved with its certified witness, panel BUTTONS only (no segmented picker, no drag on the canvas,
// no timing): `Packages/ExperiencesRound03/PhasePrism/Core/Resources/PhasePrismCurriculum.json`, entry 0 (`pp-001`,
// idea `beads`, one adjustable chamber at phase 1, one packet of harmonic 1, target phase 2) certifies `moves`
// [["chamber.0", 1]]: one move, chamber 0's phase one step forward. A move is `prism.phase [c, ±1]` (a chamber's
// phase dial) or `prism.harmonic [p, ±1]` (a packet's harmonic dial), as the scenario `completion` of
// `scenario-manifest.json` plays it (prism.phase [0, 1], play.commit: `level-solved`). In the panel a move is two
// presses: the chamber picker button of chamber 0 (`pp.choose-chamber.0`, "Choose Chamber 1"), then Phase forward
// (`pp.phase-plus`, which sends `prism.phase [c, 1]` of the chosen chamber; Phase back `pp.phase-minus` sends −1;
// Harmonic forward `pp.harmonic-plus` and Harmonic back `pp.harmonic-minus` send `prism.harmonic [p, ±1]` of the
// packet chosen with `pp.choose-packet.<p>`). Then one press of Check (`pp.commit`, `play.commit`). A picker press
// counts when the choice line (`pp.picked`, "Nothing chosen" before) changes; a step counts when the chamber's
// reading (`pp.chamber.0`) or the packet's (`pp.packet.<p>`) changes, else the moves line (`pp.moves`), else the
// canvas summary; a lost tap is retried at most 3 times and never once the value moved, so no second step is ever
// made. Solved: the status (`pp.status`) contains "Solved" (the shared `PuzzleCoreParts.statusText` gives "Solved. "
// + the sentence), or the message line (`pp.message`), the guide (`pp.guide.text`) or the canvas summary shows the
// solved sentence ("Every ring is full and every cage dark: the crystal shines.",
// `PrismGuideFeedback.solvedSentence`); a screenshot of the solved level is attached and kept.
//
// The panel's identifiers are the presenter's (`PhasePrismPresenter`, prefix "pp." through the shared
// `PuzzlePanelScaffold`): header `pp.moves`, `pp.status`, `pp.message`; the shared Check `pp.commit`; the chamber
// readings `pp.chamber.<i>`, the packet readings `pp.packet.<p>`, chamber pickers `pp.choose-chamber.<i>`, packet
// pickers `pp.choose-packet.<p>`, the choice line `pp.picked`, `pp.phase-minus`, `pp.phase-plus`,
// `pp.harmonic-minus`, `pp.harmonic-plus`; the guide sentence `pp.guide.text`. Each is found either as the bare
// identifier or as the last part of a prefixed `….<name>` form, so either naming works. Short bounded waits; the test
// stays under 90 s apart from the launch. System accessibility audits wait for the device campaign (owner ruling of
// 2026-11-13). Simulator evidence only, never device evidence.
//
// R03-G09-10 T-R03G0910-018 (agent H): the helper block (launch and tile tap, first frame, panel reveal, buttons,
// presses, Check, the solved reading, the screenshot) is the shared `PuzzlePanelUI` (lift D5, `PuzzlePanelUI.swift`)
// on this file's `panel`; the test method, the press plan, the panel identifiers, the waits and the failure texts are
// unchanged.
import Foundation
import XCTest

/// The interface test of Phase Prism: opened with the premium fixture, first frame, pp-001 solved with buttons.
final class PhasePrismUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// The candidate opens with the premium entitlement, draws its first frame and solves pp-001 by its certified
    /// witness (choose chamber 1, Phase forward, then Check); the solved status appears.
    @MainActor
    func testPremiumCandidateOpensAndSolvesLevelOneWithPanelButtons() {
        let app = PPrism.open()
        let opening = PPrism.summary(app).lowercased()
        XCTAssertTrue(opening.contains(PPrism.levelOneName) || opening.contains("level 1"),
                      "the canvas names level pp-001: \(PPrism.summary(app))")
        XCTAssertFalse(PPrism.solvedShown(app), "a fresh pp-001 is not solved")
        for press in PPrism.levelOnePlan {
            XCTAssertTrue(PPrism.press(app, press), "\(press.what) is played once")
        }
        XCTAssertTrue(PPrism.commit(app),
                      "Check solves pp-001: status '\(PPrism.statusText(app))', canvas '\(PPrism.summary(app))'")
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
        PPrism.attachScreenshot(app, named: "phase-prism-pp-001-solved", to: self)
    }
}

/// Launch arguments, identifiers, the pp-001 witness and helpers of the Phase Prism interface test. The namespace
/// `PPrism` is used by no other interface test.
enum PPrism {
    /// One panel press of the pp-001 plan: the button pressed, the reading it moves and the words of the press.
    struct Press: Equatable {
        /// The panel name of the button pressed.
        let button: String
        /// The panel name of the reading the press moves.
        let reading: String
        /// The words of the press, for failure messages.
        let what: String
    }

    /// One certified move: the dial (`chamber.<i>` a chamber's phase, `harmonic.<p>` a packet's harmonic), its
    /// index and the direction (+1 forward, −1 back).
    struct Move: Equatable {
        /// True for a chamber's phase dial, false for a packet's harmonic dial.
        let chamber: Bool
        /// The chamber or packet index.
        let index: Int
        /// The direction: +1 forward, −1 back.
        let direction: Int
    }

    /// The experience's id in the catalog.
    static let experienceID = "r03-g08.phase-prism"
    /// A first start with erased data, the candidates available and the premium unlock owned.
    static let fresh = [VC.reset, VC.skipWelcome, "-vcCandidates", "-uitestEntitlement", "premium"]
    /// The level id of pp-001 as the summary names it.
    static let levelOneName = "pp-001"
    /// The panel name of Check (`play.commit`, the shared row's "commit").
    static let commitName = "pp.commit"
    /// The panel name of the status text (the scaffold header's "status").
    static let statusName = "pp.status"
    /// The panel name of the message line (the scaffold header's "message").
    static let messageName = "pp.message"
    /// The panel name of the moves line (the scaffold header's "moves"); a step spends a move.
    static let movesName = "pp.moves"
    /// The panel name of the choice line (the chosen chamber and packet).
    static let pickedName = "pp.picked"
    /// The panel name of Phase forward (`prism.phase [c, 1]` of the chosen chamber).
    static let phasePlusName = "pp.phase-plus"
    /// The panel name of Phase back (`prism.phase [c, -1]`); pp-001's witness needs no back step.
    static let phaseMinusName = "pp.phase-minus"
    /// The panel name of Harmonic forward (`prism.harmonic [p, 1]` of the chosen packet); pp-001 needs none.
    static let harmonicPlusName = "pp.harmonic-plus"
    /// The panel name of Harmonic back (`prism.harmonic [p, -1]`).
    static let harmonicMinusName = "pp.harmonic-minus"
    /// The guide sentence label (`PhasePrismGuideView`, prefix "pp").
    static let guideTextID = "pp.guide.text"
    /// The word the status shows once the level is solved (case-sensitive, so "unsolved" does not match).
    static let solvedWord = "Solved"
    /// The feedback sentence of a solved commit (`PrismGuideFeedback.solvedSentence`).
    static let solvedSentence = "Every ring is full and every cage dark: the crystal shines."

    /// The panel name of the picker button of chamber `chamber`.
    static func chooseChamber(_ chamber: Int) -> String { "pp.choose-chamber.\(chamber)" }
    /// The panel name of the picker button of packet `packet`.
    static func choosePacket(_ packet: Int) -> String { "pp.choose-packet.\(packet)" }
    /// The panel name of chamber `chamber`'s reading.
    static func chamberReading(_ chamber: Int) -> String { "pp.chamber.\(chamber)" }
    /// The panel name of packet `packet`'s source reading.
    static func packetReading(_ packet: Int) -> String { "pp.packet.\(packet)" }

    /// The certified witness of pp-001 (curriculum entry 0, `moves`, read 2026-12-11): [["chamber.0", 1]], chamber
    /// 0's phase one step forward (phase 1 to the target phase 2). The same move as the manifest's `completion`
    /// scenario (`prism.phase [0, 1]`, then `play.commit`).
    static let levelOneWitness: [Move] = [Move(chamber: true, index: 0, direction: 1)]

    /// pp-001's panel presses, in the witness's order; Check follows them.
    static let levelOnePlan: [Press] = plan(levelOneWitness)

    /// The step button of a chamber's phase (`chamber` true) or a packet's harmonic in direction `direction`.
    static func stepButton(chamber: Bool, direction: Int) -> String {
        if chamber { return direction > 0 ? phasePlusName : phaseMinusName }
        return direction > 0 ? harmonicPlusName : harmonicMinusName
    }

    /// The presses of `witness`: each move is its picker (skipped when the previous move of the same kind chose the
    /// same chamber or packet), then the step button of its dial and direction. A plain loop keeps the type checker
    /// fast.
    static func plan(_ witness: [Move]) -> [Press] {
        var presses: [Press] = []
        var chosenChamber: Int?
        var chosenPacket: Int?
        for (offset, move) in witness.enumerated() {
            let number = offset + 1
            let way = move.direction > 0 ? "forward" : "back"
            if move.chamber {
                if chosenChamber != move.index {
                    presses.append(Press(button: chooseChamber(move.index), reading: pickedName,
                                         what: "move \(number): choose chamber \(move.index)"))
                    chosenChamber = move.index
                }
                presses.append(Press(button: stepButton(chamber: true, direction: move.direction),
                                     reading: chamberReading(move.index),
                                     what: "move \(number): chamber \(move.index) phase \(way)"))
            } else {
                if chosenPacket != move.index {
                    presses.append(Press(button: choosePacket(move.index), reading: pickedName,
                                         what: "move \(number): choose packet \(move.index)"))
                    chosenPacket = move.index
                }
                presses.append(Press(button: stepButton(chamber: false, direction: move.direction),
                                     reading: packetReading(move.index),
                                     what: "move \(number): packet \(move.index) harmonic \(way)"))
            }
        }
        return presses
    }

    /// The panel of this test for the shared helper `PuzzlePanelUI` (D5): the Phase Prism tile (the eighth premium
    /// tile, after the 50 free ones), Check, the status, the message line, the moves line, the guide sentence and the
    /// solved texts above.
    static let panel = PuzzlePanelUI.Panel(
        naming: .scaffold, prefix: "pp.", experienceID: experienceID, displayName: "Phase Prism",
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

    /// Launches a fresh app, taps the Phase Prism tile (closing a paywall that shows before the store answered) and
    /// waits for the first frame.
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
