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
    /// The longest a single check waits.
    static let shortWait: TimeInterval = 5
    /// The most taps of one button for one step, lost taps included.
    static let maxTaps = 3
    /// The most scrolls of the catalog to reach the tile (the third premium tile, after the 50 free ones, Harmonic
    /// Helix and Ripple Clockwork), and the most drags of the controls to reach a button.
    static let maxScrolls = 40
    static let maxDrags = 12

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

    /// The control `name` of the panel, of any element type: the bare identifier or the port's prefixed form.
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
    static func wait(_ timeout: TimeInterval = PS.shortWait, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition(), Date() < deadline { usleep(200_000) }
        return condition()
    }

    /// Launches a fresh app, taps the Prism Symphony tile (closing a paywall that shows before the store answered)
    /// and waits for the first frame.
    @MainActor
    static func open(file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        let app = launchApp(arguments: fresh)
        waitFor(element(app, "vc.route.catalog"), timeout: VC.firstWait, file: file, line: line)
        let tile = element(app, VC.tilePrefix + experienceID)
        for _ in 0..<maxScrolls where !(tile.exists && tile.isHittable) { scrollCatalog(app) }
        XCTAssertTrue(tile.exists && tile.isHittable, "the Prism Symphony tile is shown with -vcCandidates",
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
                                               "ps.", ".ps.")).firstMatch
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

    /// Plays one certified press: the button is tapped until its reading (or, without a reading, the canvas summary)
    /// moves, at most `maxTaps` taps and never once it moved; true when it moved.
    @MainActor
    static func press(_ app: XCUIApplication, _ move: Move, file: StaticString = #filePath,
                      line: UInt = #line) -> Bool {
        guard let target = button(app, move.button, file: file, line: line) else { return false }
        let shown = control(app, move.reading)
        let watched: () -> String = { shown.exists ? reading(shown) : summary(app) }
        let before = watched()
        var taps = 0
        var moved = false
        while !moved, taps < maxTaps {
            target.tap()
            taps += 1
            moved = wait { watched() != before }
        }
        XCTAssertTrue(moved, "\(move.what) (\(move.button)) moved nothing in \(taps) taps", file: file, line: line)
        return moved
    }

    /// Taps Commit until the level reads solved, at most `maxTaps` taps (a commit after the solve is refused and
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
