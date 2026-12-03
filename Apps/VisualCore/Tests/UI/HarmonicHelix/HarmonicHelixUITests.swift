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
    /// The longest a single check waits.
    static let shortWait: TimeInterval = 5
    /// The most taps of one button for one step, lost taps included.
    static let maxTaps = 3
    /// The most scrolls of the catalog to reach the tile, and the most drags of the controls to reach a button.
    /// The tile is the first premium one, after the 50 free tiles: about 25 swipes on a phone.
    static let maxScrolls = 40
    static let maxDrags = 12

    // hh-001's certified witness (curriculum entry 0, read 2026-12-03): dial 0 starts at step 8 of 16 steps and is
    // turned −1 three times to the target step 5; readings are 1-based.
    /// hh-001's certified turns, in the witness's order; Commit follows them.
    static let levelOnePlan: [Move] = [
        Move(button: dialOneMinus, before: "step 9 of 16", after: "step 8 of 16", what: "turn 1 of dial 1 by −1"),
        Move(button: dialOneMinus, before: "step 8 of 16", after: "step 7 of 16", what: "turn 2 of dial 1 by −1"),
        Move(button: dialOneMinus, before: "step 7 of 16", after: "step 6 of 16", what: "turn 3 of dial 1 by −1"),
    ]

    /// The control `name` of the panel, of any element type.
    @MainActor
    static func control(_ app: XCUIApplication, _ name: String) -> XCUIElement { element(app, prefix + name) }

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

    /// The guide sentence, or "".
    @MainActor
    static func guideText(_ app: XCUIApplication) -> String {
        let text = element(app, guideTextID)
        return text.exists ? text.label : ""
    }

    /// Whether the solved sentence shows in the guide or the canvas summary.
    @MainActor
    static func solvedShown(_ app: XCUIApplication) -> Bool {
        guideText(app).contains(solvedSentence) || summary(app).contains(solvedSentence)
    }

    /// Waits until `condition` holds, polling every 0.2 s up to `timeout`; true when it does.
    @MainActor
    static func wait(_ timeout: TimeInterval = HH.shortWait, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition(), Date() < deadline { usleep(200_000) }
        return condition()
    }

    /// Launches a fresh app, taps the Harmonic Helix tile (closing a paywall that shows before the store answered)
    /// and waits for the first frame.
    @MainActor
    static func open(file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        let app = launchApp(arguments: fresh)
        waitFor(element(app, "vc.route.catalog"), timeout: VC.firstWait, file: file, line: line)
        let tile = element(app, VC.tilePrefix + experienceID)
        for _ in 0..<maxScrolls where !(tile.exists && tile.isHittable) { scrollCatalog(app) }
        XCTAssertTrue(tile.exists && tile.isHittable, "the Harmonic Helix tile is shown with -vcCandidates",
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
        app.scrollViews.containing(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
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

    /// Plays one certified turn: the dial reading must read `move.before`; the button is tapped until the reading
    /// (or, without a reading, the canvas summary) moves, at most `maxTaps` taps and never once it moved; the turn
    /// counts when the reading then reads `move.after`.
    @MainActor
    static func turn(_ app: XCUIApplication, _ move: Move, file: StaticString = #filePath,
                     line: UInt = #line) -> Bool {
        guard let target = button(app, move.button, file: file, line: line) else { return false }
        let dial = control(app, dialOneReading)
        let watched: () -> String = { dial.exists ? reading(dial) : summary(app) }
        if dial.exists {
            XCTAssertEqual(reading(dial), move.before, "dial 1 reads \(move.before) before \(move.what)",
                           file: file, line: line)
        }
        let before = watched()
        var taps = 0
        var moved = false
        while !moved, taps < maxTaps {
            target.tap()
            taps += 1
            moved = wait { watched() != before }
        }
        guard moved else {
            XCTFail("\(move.what) (\(move.button)) moved nothing in \(taps) taps", file: file, line: line)
            return false
        }
        guard dial.exists else { return true }
        _ = wait { reading(dial) == move.after }
        XCTAssertEqual(reading(dial), move.after, "\(move.what) moves dial 1 to \(move.after) in \(taps) taps",
                       file: file, line: line)
        return reading(dial) == move.after
    }

    /// Taps Commit until the solved sentence shows, at most `maxTaps` taps (a commit after the solve is refused and
    /// changes nothing); true when it shows.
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
