// BesselFountainUITests — feature R03-G07-10 T-R03G0710-014 (agent K) (US1; FR-R03G0710-011; research R8),
// modelled on `GradientLocksmithUITests` (R03-G06-10 T-R03G0610-016): Bessel Fountain (R03-G07), the premium
// candidate, played inside the one app. A fresh start (`-vcResetData`, `-vcSkipWelcome`) with `-vcCandidates`
// (DebugLaunch: the candidates' catalog entries become available and are registered) and `-uitestEntitlement premium`
// (EntitlementFixture: the fake store owns the premium unlock) shows the Bessel Fountain tile
// (`vc.tile.r03-g07.bessel-fountain`); tapping it opens the experience route. The tile is tapped rather than opened
// with `-openExperience`: the debug open runs right after `startStore()`, before the fake store's first answer, so a
// premium id could still read as locked there; a paywall that shows anyway is closed and the tile tapped again (at
// most 3 times).
//
// The first frame: the session canvas (`session.canvas`) exists, the preparation view is gone, no failure view shows
// and the canvas is labelled with the presenter's summary (not the bare id the host falls back to).
//
// Level bf-001 is solved with its certified witness, panel BUTTONS only (no segmented picker, no drag on the canvas,
// no timing): `Packages/ExperiencesRound03/BesselFountain/Core/Resources/BesselFountainCurriculum.json`, entry 0
// (`bf-001`, idea `oneCrown`, one amplitude slot, one crown) certifies `steps` [[0, "level", 1]]: one step, slot 0's
// level dial one step up. A step [slot, dial, direction] is `fountain.step [s, d, ±1]` (dial 0 the mode dial, 1 the
// level dial), exactly the scenario `completion` of `scenario-manifest.json` (fountain.step [0, 1, 1], play.commit:
// `level-solved`). In the panel a step is two presses: the slot picker button of slot 0 (`bf.choose.0`, "Choose
// Slot 1"), then Level up (`bf.level-up`, which sends `fountain.step [s, 1, 1]` of the chosen slot; Level down
// `bf.level-down` sends −1, Mode up `bf.mode-up` and Mode down `bf.mode-down` the mode dial). Then one press of Check
// (`bf.commit`, `play.commit`). A picker press counts when the choice line (`bf.picked`, "Nothing chosen" before)
// changes; a step counts when slot 0's reading (`bf.slot.0`) changes, else the moves line (`bf.moves`), else the
// canvas summary; a lost tap is retried at most 3 times and never once the value moved, so no second step is ever
// made. Solved: the status (`bf.status`) contains "Solved" (the shared `PuzzleCoreParts.statusText` gives "Solved. "
// + the sentence), or the message line (`bf.message`), the guide (`bf.guide.text`) or the canvas summary shows the
// solved sentence ("Every crown is reached and no lid is touched: the fountain rises.",
// `FountainGuideFeedback.solvedSentence`); a screenshot of the solved level is attached and kept.
//
// The panel's identifiers are the presenter's (`BesselFountainPresenter`, prefix "bf." through the shared
// `PuzzlePanelScaffold`): header `bf.moves`, `bf.status`, `bf.message`; the shared Check `bf.commit`; the slot
// readings `bf.slot.<s>`, slot pickers `bf.choose.<s>`, the choice line `bf.picked`, Mode down `bf.mode-down`, Mode
// up `bf.mode-up`, Level down `bf.level-down` and Level up `bf.level-up`; the guide sentence `bf.guide.text`. Each is
// found either as the bare identifier or as the last part of a prefixed `….<name>` form, so either naming works.
// Short bounded waits; the test stays under 90 s apart from the launch. System accessibility audits wait for the
// device campaign (owner ruling of 2026-11-13). Simulator evidence only, never device evidence.
import Foundation
import XCTest

/// The interface test of Bessel Fountain: opened with the premium fixture, first frame, bf-001 solved with buttons.
final class BesselFountainUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// The candidate opens with the premium entitlement, draws its first frame and solves bf-001 by its certified
    /// witness (choose slot 1, Level up, then Check); the solved status appears.
    @MainActor
    func testPremiumCandidateOpensAndSolvesLevelOneWithPanelButtons() {
        let app = BF.open()
        let opening = BF.summary(app).lowercased()
        XCTAssertTrue(opening.contains(BF.levelOneName) || opening.contains("level 1"),
                      "the canvas names level bf-001: \(BF.summary(app))")
        XCTAssertFalse(BF.solvedShown(app), "a fresh bf-001 is not solved")
        for press in BF.levelOnePlan {
            XCTAssertTrue(BF.press(app, press), "\(press.what) is played once")
        }
        XCTAssertTrue(BF.commit(app),
                      "Check solves bf-001: status '\(BF.statusText(app))', canvas '\(BF.summary(app))'")
        XCTAssertFalse(element(app, "session.failure").exists, "no failure")
        BF.attachScreenshot(app, named: "bessel-fountain-bf-001-solved", to: self)
    }
}

/// Launch arguments, identifiers, the bf-001 witness and helpers of the Bessel Fountain interface test. The
/// namespace `BF` is used by no other interface test.
enum BF {
    /// One panel press of the bf-001 plan: the button pressed, the reading it moves and the words of the press.
    struct Press: Equatable {
        /// The panel name of the button pressed.
        let button: String
        /// The panel name of the reading the press moves.
        let reading: String
        /// The words of the press, for failure messages.
        let what: String
    }

    /// The experience's id in the catalog.
    static let experienceID = "r03-g07.bessel-fountain"
    /// A first start with erased data, the candidates available and the premium unlock owned.
    static let fresh = [VC.reset, VC.skipWelcome, "-vcCandidates", "-uitestEntitlement", "premium"]
    /// The level id of bf-001 as the summary names it.
    static let levelOneName = "bf-001"
    /// The panel name of Check (`play.commit`, the shared row's "commit").
    static let commitName = "bf.commit"
    /// The panel name of the status text (the scaffold header's "status").
    static let statusName = "bf.status"
    /// The panel name of the message line (the scaffold header's "message").
    static let messageName = "bf.message"
    /// The panel name of the moves line (the scaffold header's "moves"); a step spends a move.
    static let movesName = "bf.moves"
    /// The panel name of the choice line (the chosen slot).
    static let pickedName = "bf.picked"
    /// The panel name of Level up (`fountain.step [s, 1, 1]` of the chosen slot).
    static let levelUpName = "bf.level-up"
    /// The panel name of Level down (`fountain.step [s, 1, -1]`); bf-001's witness needs no down step.
    static let levelDownName = "bf.level-down"
    /// The panel name of Mode up (`fountain.step [s, 0, 1]`); bf-001's witness needs no mode step.
    static let modeUpName = "bf.mode-up"
    /// The panel name of Mode down (`fountain.step [s, 0, -1]`).
    static let modeDownName = "bf.mode-down"
    /// The guide sentence label (`BesselFountainGuideView`, prefix "bf").
    static let guideTextID = "bf.guide.text"
    /// The word the status shows once the level is solved (case-sensitive, so "unsolved" does not match).
    static let solvedWord = "Solved"
    /// The feedback sentence of a solved commit (`FountainGuideFeedback.solvedSentence`).
    static let solvedSentence = "Every crown is reached and no lid is touched: the fountain rises."
    /// The longest a single check waits.
    static let shortWait: TimeInterval = 5
    /// The most taps of one button for one step, lost taps included.
    static let maxTaps = 3
    /// The most scrolls of the catalog to reach the tile (the seventh premium tile, after the 50 free ones, Harmonic
    /// Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago, Color Alchemy Spires and Gradient Locksmith),
    /// and the most drags of the controls to reach a button.
    static let maxScrolls = 40
    static let maxDrags = 12

    /// The panel name of the picker button of slot `slot`.
    static func choose(_ slot: Int) -> String { "bf.choose.\(slot)" }
    /// The panel name of slot `slot`'s reading.
    static func slotReading(_ slot: Int) -> String { "bf.slot.\(slot)" }

    /// The certified witness of bf-001 (curriculum entry 0, `steps`, read 2026-12-06): `[slot, dial, direction]`
    /// triples, dial 0 the mode dial and 1 the level dial, direction +1 up and −1 down. bf-001 (idea `oneCrown`, one
    /// amplitude slot, one crown) rises with one step: slot 0's level dial one step up. The same move as the
    /// manifest's `completion` scenario (`fountain.step [0, 1, 1]`, then `play.commit`).
    static let levelOneWitness: [[Int]] = [[0, 1, 1]]

    /// bf-001's panel presses, in the witness's order; Check follows them.
    static let levelOnePlan: [Press] = plan(levelOneWitness)

    /// The step button of `dial` (0 mode, 1 level) in direction `direction` (+1 up, −1 down).
    static func stepButton(dial: Int, direction: Int) -> String {
        if dial == 0 { return direction > 0 ? modeUpName : modeDownName }
        return direction > 0 ? levelUpName : levelDownName
    }

    /// The presses of `witness` (`[slot, dial, direction]` triples): each step is the slot picker (skipped when the
    /// previous step chose the same slot), then the step button of its dial and direction. A plain loop keeps the
    /// type checker fast.
    static func plan(_ witness: [[Int]]) -> [Press] {
        var presses: [Press] = []
        var chosen: Int?
        for (offset, move) in witness.enumerated() {
            let slot = move[0]
            let dial = move[1]
            let direction = move[2]
            let number = offset + 1
            if chosen != slot {
                presses.append(Press(button: choose(slot), reading: pickedName,
                                     what: "move \(number): choose slot \(slot)"))
                chosen = slot
            }
            let dialName = dial == 0 ? "mode" : "level"
            let way = direction > 0 ? "up" : "down"
            presses.append(Press(button: stepButton(dial: dial, direction: direction), reading: slotReading(slot),
                                 what: "move \(number): slot \(slot) \(dialName) \(way)"))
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

    /// The message line, or "".
    @MainActor
    static func messageText(_ app: XCUIApplication) -> String { reading(control(app, messageName)) }

    /// The guide sentence, or "".
    @MainActor
    static func guideText(_ app: XCUIApplication) -> String {
        let text = element(app, guideTextID)
        return text.exists ? text.label : ""
    }

    /// Whether the status says "Solved" or the solved sentence shows in the message line, the guide or the canvas
    /// summary.
    @MainActor
    static func solvedShown(_ app: XCUIApplication) -> Bool {
        statusText(app).contains(solvedWord) || messageText(app).contains(solvedSentence)
            || guideText(app).contains(solvedSentence) || summary(app).contains(solvedSentence)
    }

    /// Waits until `condition` holds, polling every 0.2 s up to `timeout`; true when it does.
    @MainActor
    static func wait(_ timeout: TimeInterval = BF.shortWait, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition(), Date() < deadline { usleep(200_000) }
        return condition()
    }

    /// Launches a fresh app, taps the Bessel Fountain tile (closing a paywall that shows before the store answered)
    /// and waits for the first frame.
    @MainActor
    static func open(file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        let app = launchApp(arguments: fresh)
        waitFor(element(app, "vc.route.catalog"), timeout: VC.firstWait, file: file, line: line)
        let tile = element(app, VC.tilePrefix + experienceID)
        for _ in 0..<maxScrolls where !(tile.exists && tile.isHittable) { scrollCatalog(app) }
        XCTAssertTrue(tile.exists && tile.isHittable, "the Bessel Fountain tile is shown with -vcCandidates",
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
                                               "bf.", ".bf.")).firstMatch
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
