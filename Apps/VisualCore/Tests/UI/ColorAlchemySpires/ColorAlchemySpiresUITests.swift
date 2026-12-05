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
    /// The longest a single check waits.
    static let shortWait: TimeInterval = 5
    /// The most taps of one button for one step, lost taps included.
    static let maxTaps = 3
    /// The most scrolls of the catalog to reach the tile (the fifth premium tile, after the 50 free ones, Harmonic
    /// Helix, Ripple Clockwork, Prism Symphony and Harmonic Archipelago), and the most drags of the controls to reach
    /// a button.
    static let maxScrolls = 40
    static let maxDrags = 12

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

    /// The control `name` of the panel, of any element type: the bare identifier or a prefixed form.
    @MainActor
    static func control(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ OR identifier ENDSWITH %@", name, "." + name))
            .firstMatch
    }

    /// The value of `target` as text, else its label, else "" when it is not there.
    @MainActor
    static func reading(_ target: XCUIElement) -> String {
        guard target.exists else { return "" }
        if let value = target.value as? String, !value.isEmpty { return value }
        return target.label
    }

    /// The canvas summary (the presenter's description), or "".
    @MainActor
    static func summary(_ app: XCUIApplication) -> String {
        let canvas = element(app, VC.canvas)
        return canvas.exists ? canvas.label : ""
    }

    /// The status text, or "".
    @MainActor
    static func statusText(_ app: XCUIApplication) -> String { reading(control(app, statusName)) }

    /// The guide sentence, or "".
    @MainActor
    static func guideText(_ app: XCUIApplication) -> String {
        let text = element(app, guideTextID)
        return text.exists ? text.label : ""
    }

    /// Whether the status says "Solved" or the solved sentence shows in the guide or the canvas summary.
    @MainActor
    static func solvedShown(_ app: XCUIApplication) -> Bool {
        statusText(app).contains(solvedWord) || guideText(app).contains(solvedSentence)
            || summary(app).contains(solvedSentence)
    }

    /// Waits until `condition` holds, polling every 0.2 s up to `timeout`; true when it does.
    @MainActor
    static func wait(_ timeout: TimeInterval = CAS.shortWait, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition(), Date() < deadline { usleep(200_000) }
        return condition()
    }

    /// Launches a fresh app, taps the Color Alchemy Spires tile (closing a paywall that shows before the store
    /// answered) and waits for the first frame.
    @MainActor
    static func open(file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        let app = launchApp(arguments: fresh)
        waitFor(element(app, "vc.route.catalog"), timeout: VC.firstWait, file: file, line: line)
        let tile = element(app, VC.tilePrefix + experienceID)
        for _ in 0..<maxScrolls where !(tile.exists && tile.isHittable) { scrollCatalog(app) }
        XCTAssertTrue(tile.exists && tile.isHittable, "the Color Alchemy Spires tile is shown with -vcCandidates",
                      file: file, line: line)
        let route = element(app, "vc.route.experience")
        let paywall = element(app, "vc.paywall")
        var taps = 0
        while !route.exists, taps < maxTaps {
            tile.tap()
            taps += 1
            _ = wait { route.exists || paywall.exists }
            if paywall.exists {
                // The store had not answered yet: close the paywall and tap again (the entitlement is owned).
                let close = element(app, "vc.paywall.close")
                if close.exists { close.tap() }
                _ = waitUntilGone(paywall, timeout: shortWait)
                usleep(500_000)
            }
        }
        waitFor(route, timeout: VC.wait, "the premium candidate opens with the entitlement", file: file, line: line)
        waitForFirstFrame(app, file: file, line: line)
        return app
    }

    /// Waits for the first frame: the canvas exists, the preparation view is gone, no failure view shows and the
    /// canvas carries the presenter's summary.
    @MainActor
    static func waitForFirstFrame(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        waitFor(element(app, VC.canvas), timeout: VC.firstWait, "the canvas appears", file: file, line: line)
        XCTAssertTrue(waitUntilGone(element(app, "session.preparing"), timeout: VC.wait),
                      "the preparation ends", file: file, line: line)
        XCTAssertFalse(element(app, "session.failure").exists, "no failure view", file: file, line: line)
        XCTAssertTrue(wait(VC.wait) { !summary(app).isEmpty && summary(app) != experienceID },
                      "the canvas is labelled with the summary: '\(summary(app))'", file: file, line: line)
    }

    /// The scroll view that holds the panel below the canvas.
    @MainActor
    static func controlsList(_ app: XCUIApplication) -> XCUIElement {
        app.scrollViews.containing(NSPredicate(format: "identifier BEGINSWITH %@ OR identifier CONTAINS %@",
                                               "cas.", ".cas.")).firstMatch
    }

    /// Scrolls the panel with slow drags near its left edge until `target` can be tapped, at most `maxDrags`; true
    /// when it can.
    @MainActor
    @discardableResult
    static func reveal(_ app: XCUIApplication, _ target: XCUIElement, file: StaticString = #filePath,
                       line: UInt = #line) -> Bool {
        var drags = 0
        while target.exists, !target.isHittable, drags < maxDrags {
            let list = controlsList(app)
            let area = list.exists ? list : app.windows.firstMatch
            let up = target.frame.midY > area.frame.midY
            let start = area.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: up ? 0.7 : 0.3))
                .withOffset(CGVector(dx: 8, dy: 0))
            let end = area.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: up ? 0.3 : 0.7))
                .withOffset(CGVector(dx: 8, dy: 0))
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
            drags += 1
        }
        let shown = target.exists && target.isHittable
        XCTAssertTrue(shown, "not reached by scrolling the panel: \(target)", file: file, line: line)
        return shown
    }

    /// The panel button `name`, waited for and scrolled into view; nil when it is not there.
    @MainActor
    static func button(_ app: XCUIApplication, _ name: String, file: StaticString = #filePath,
                       line: UInt = #line) -> XCUIElement? {
        let target = control(app, name)
        guard target.exists || waitFor(target, timeout: shortWait, "\(name) is there", file: file, line: line),
              reveal(app, target, file: file, line: line) else { return nil }
        return target
    }

    /// What `press` is watched by: its reading when the panel has one, else the moves line, else the canvas summary.
    @MainActor
    static func watched(_ app: XCUIApplication, _ press: Press) -> String {
        let shown = control(app, press.reading)
        if shown.exists { return reading(shown) }
        let moves = control(app, movesName)
        return moves.exists ? reading(moves) : summary(app)
    }

    /// Plays one panel press: the button is tapped until its watched text (see ``watched(_:_:)``) moves, at most
    /// `maxTaps` taps and never once it moved; true when it moved.
    @MainActor
    static func press(_ app: XCUIApplication, _ press: Press, file: StaticString = #filePath,
                      line: UInt = #line) -> Bool {
        guard let target = button(app, press.button, file: file, line: line) else { return false }
        let before = watched(app, press)
        var taps = 0
        var moved = false
        while !moved, taps < maxTaps {
            target.tap()
            taps += 1
            moved = wait { watched(app, press) != before }
        }
        XCTAssertTrue(moved, "\(press.what) (\(press.button)) moved nothing in \(taps) taps", file: file, line: line)
        return moved
    }

    /// Taps Check until the level reads solved, at most `maxTaps` taps (a commit after the solve is refused and
    /// changes nothing); true when it does.
    @MainActor
    static func commit(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) -> Bool {
        guard let target = button(app, commitName, file: file, line: line) else { return false }
        var taps = 0
        var solved = false
        while !solved, taps < maxTaps {
            target.tap()
            taps += 1
            solved = wait { solvedShown(app) }
        }
        return solved
    }

    /// Adds a screenshot that is kept with the result.
    @MainActor
    static func attachScreenshot(_ app: XCUIApplication, named name: String, to test: XCTestCase) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        test.add(shot)
    }
}
