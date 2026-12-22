// PuzzlePanelUI — feature R03-G09-10 T-R03G0910-017 (agent H) (lift D5; research R2; contracts/api.md D5): the
// helper block the interface tests of the round-three puzzles repeated under their panel prefixes (Harmonic Helix,
// Ripple Clockwork, Prism Symphony, Harmonic Archipelago, Color Alchemy Spires, Gradient Locksmith, Bessel Fountain,
// Phase Prism; R03-G01-10 … R03-G08-10), once, for every puzzle played inside the one app with panel buttons.
//
// A test names its panel (`Panel`: the identifier prefix and how controls are named, the catalog id, the tile's
// display name, the panel names of Check, the status, message and moves lines, the guide sentence label and the
// solved texts) and keeps its own launch arguments, press plan and test method. The helper launches the app, scrolls
// the catalog to the tile and taps it (closing a paywall that shows before the fake store answered, at most 3 taps),
// waits for the first frame, reveals a panel button with slow drags of the controls list, plays a press until its
// watched reading moves (at most 3 taps, never once it moved), taps Check until the level reads solved and attaches
// a screenshot. Every wait, bound and failure text is the one the eight files held word for word; the tile's
// display name is the only part of a message that comes from the panel.
//
// Buttons only: no segmented picker, no drag on the canvas and no timing (a drag scrolls the controls list only, to
// bring a button into view). Short bounded waits. Simulator evidence only, never device evidence. Uses `VC`,
// `launchApp`, `element`, `waitFor`, `waitUntilGone` and `scrollCatalog` of `AppUITestSupport.swift`.
import Foundation
import XCTest

/// The shared panel helpers of the puzzle interface tests: launch and tile tap, first frame, panel buttons, presses
/// watched by a reading, Check until solved and a kept screenshot.
enum PuzzlePanelUI {
    /// How a panel's control names map to accessibility identifiers.
    enum Naming: Equatable {
        /// `PuzzlePanelScaffold` panels: a control is found as the bare identifier (`pp.commit`) or as the last part
        /// of a prefixed `….pp.commit` form; the controls list holds an identifier that begins with the prefix or
        /// contains it after a dot.
        case scaffold
        /// `ExperienceActionPort` panels: a control is exactly the prefix followed by its name
        /// (`experience.<id>.commit`); the controls list holds an identifier that begins with the prefix.
        case port
    }

    /// The panel of one puzzle's interface test.
    struct Panel: Equatable {
        /// How control names map to identifiers.
        let naming: Naming
        /// The identifier prefix of the panel's controls (`"pp."`, or `"experience.<id>."` for a port panel).
        let prefix: String
        /// The experience's id in the catalog; the tile is `VC.tilePrefix` + this id.
        let experienceID: String
        /// The tile's display name, for the failure text of a tile that is not shown.
        let displayName: String
        /// The panel name of Check or Commit (`play.commit`).
        let commitName: String
        /// The panel name of the status text, or nil when the panel has none the test reads.
        let statusName: String?
        /// The panel name of the message line, or nil when the test does not read it.
        let messageName: String?
        /// The panel name of the moves line, or nil when a press is watched by its reading and the canvas only.
        let movesName: String?
        /// The guide sentence label.
        let guideTextID: String
        /// The feedback sentence of a solved commit.
        let solvedSentence: String
        /// The word the status shows once the level is solved (case-sensitive, so "unsolved" does not match); read
        /// only when the panel names a status.
        var solvedWord: String = "Solved"

        /// The identifier of the experience's catalog tile.
        var tileID: String { VC.tilePrefix + experienceID }
    }

    /// The longest a single check waits.
    static let shortWait: TimeInterval = 5
    /// The most taps of one button for one step, lost taps included (and the most taps of the tile).
    static let maxTaps = 3
    /// The most scrolls of the catalog to reach the tile (the round-three premium tiles follow the 50 free ones).
    static let maxScrolls = 40
    /// The most drags of the controls list to reach a button.
    static let maxDrags = 12

    /// The control `name` of `panel`, of any element type (see ``Naming``).
    @MainActor
    static func control(_ app: XCUIApplication, _ panel: Panel, _ name: String) -> XCUIElement {
        switch panel.naming {
        case .port:
            return element(app, panel.prefix + name)
        case .scaffold:
            return app.descendants(matching: .any)
                .matching(NSPredicate(format: "identifier == %@ OR identifier ENDSWITH %@", name, "." + name))
                .firstMatch
        }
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

    /// The status text, or "" (also when the panel names no status).
    @MainActor
    static func statusText(_ app: XCUIApplication, _ panel: Panel) -> String {
        guard let name = panel.statusName else { return "" }
        return reading(control(app, panel, name))
    }

    /// The message line, or "" (also when the panel names no message line).
    @MainActor
    static func messageText(_ app: XCUIApplication, _ panel: Panel) -> String {
        guard let name = panel.messageName else { return "" }
        return reading(control(app, panel, name))
    }

    /// The guide sentence, or "".
    @MainActor
    static func guideText(_ app: XCUIApplication, _ panel: Panel) -> String {
        let text = element(app, panel.guideTextID)
        return text.exists ? text.label : ""
    }

    /// Whether the status says the solved word, or the solved sentence shows in the message line, the guide or the
    /// canvas summary; a status or message line the panel does not name is not read.
    @MainActor
    static func solvedShown(_ app: XCUIApplication, _ panel: Panel) -> Bool {
        if panel.statusName != nil, statusText(app, panel).contains(panel.solvedWord) { return true }
        if panel.messageName != nil, messageText(app, panel).contains(panel.solvedSentence) { return true }
        return guideText(app, panel).contains(panel.solvedSentence) || summary(app).contains(panel.solvedSentence)
    }

    /// Waits until `condition` holds, polling every 0.2 s up to `timeout`; true when it does.
    @MainActor
    static func wait(_ timeout: TimeInterval = PuzzlePanelUI.shortWait, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition(), Date() < deadline { usleep(200_000) }
        return condition()
    }

    /// Launches a fresh app with `arguments`, taps the panel's tile (closing a paywall that shows before the store
    /// answered) and waits for the first frame.
    @MainActor
    static func open(_ panel: Panel, arguments: [String], file: StaticString = #filePath,
                     line: UInt = #line) -> XCUIApplication {
        let app = launchApp(arguments: arguments)
        waitFor(element(app, "vc.route.catalog"), timeout: VC.firstWait, file: file, line: line)
        let tile = element(app, panel.tileID)
        for _ in 0..<maxScrolls where !(tile.exists && tile.isHittable) { scrollCatalog(app) }
        XCTAssertTrue(tile.exists && tile.isHittable, "the \(panel.displayName) tile is shown with -vcCandidates",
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
        waitForFirstFrame(app, panel, file: file, line: line)
        return app
    }

    /// Waits for the first frame: the canvas exists, the preparation view is gone, no failure view shows and the
    /// canvas carries the presenter's summary (not the bare id the host falls back to).
    @MainActor
    static func waitForFirstFrame(_ app: XCUIApplication, _ panel: Panel, file: StaticString = #filePath,
                                  line: UInt = #line) {
        waitFor(element(app, VC.canvas), timeout: VC.firstWait, "the canvas appears", file: file, line: line)
        XCTAssertTrue(waitUntilGone(element(app, "session.preparing"), timeout: VC.wait),
                      "the preparation ends", file: file, line: line)
        XCTAssertFalse(element(app, "session.failure").exists, "no failure view", file: file, line: line)
        XCTAssertTrue(wait(VC.wait) { !summary(app).isEmpty && summary(app) != panel.experienceID },
                      "the canvas is labelled with the summary: '\(summary(app))'", file: file, line: line)
    }

    /// The scroll view that holds the panel below the canvas.
    @MainActor
    static func controlsList(_ app: XCUIApplication, _ panel: Panel) -> XCUIElement {
        switch panel.naming {
        case .port:
            return app.scrollViews.containing(NSPredicate(format: "identifier BEGINSWITH %@", panel.prefix))
                .firstMatch
        case .scaffold:
            return app.scrollViews.containing(NSPredicate(format: "identifier BEGINSWITH %@ OR identifier CONTAINS %@",
                                                          panel.prefix, "." + panel.prefix)).firstMatch
        }
    }

    /// Scrolls the panel with slow drags near its left edge until `target` can be tapped, at most `maxDrags`; true
    /// when it can.
    @MainActor
    @discardableResult
    static func reveal(_ app: XCUIApplication, _ panel: Panel, _ target: XCUIElement,
                       file: StaticString = #filePath, line: UInt = #line) -> Bool {
        var drags = 0
        while target.exists, !target.isHittable, drags < maxDrags {
            let list = controlsList(app, panel)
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
    static func button(_ app: XCUIApplication, _ panel: Panel, _ name: String, file: StaticString = #filePath,
                       line: UInt = #line) -> XCUIElement? {
        let target = control(app, panel, name)
        guard target.exists || waitFor(target, timeout: shortWait, "\(name) is there", file: file, line: line),
              reveal(app, panel, target, file: file, line: line) else { return nil }
        return target
    }

    /// Taps `target` until `condition` holds, at most `maxTaps` taps and never once it holds (each tap waits up to
    /// `shortWait`); whether it holds and the taps made.
    @MainActor
    static func tap(_ target: XCUIElement, until condition: () -> Bool) -> (done: Bool, taps: Int) {
        var taps = 0
        var done = false
        while !done, taps < maxTaps {
            target.tap()
            taps += 1
            done = wait(shortWait, condition)
        }
        return (done, taps)
    }

    /// What a press is watched by: the reading `name` when the panel has it, else the moves line when the panel
    /// names one and has it, else the canvas summary.
    @MainActor
    static func watched(_ app: XCUIApplication, _ panel: Panel, reading name: String) -> String {
        let shown = control(app, panel, name)
        if shown.exists { return reading(shown) }
        if let movesName = panel.movesName {
            let moves = control(app, panel, movesName)
            if moves.exists { return reading(moves) }
        }
        return summary(app)
    }

    /// Plays one panel press: the button `button` is tapped until its watched text (see
    /// ``watched(_:_:reading:)``) moves, at most `maxTaps` taps and never once it moved; true when it moved. `what`
    /// names the press in the failure text.
    @MainActor
    static func press(_ app: XCUIApplication, _ panel: Panel, button name: String, reading readingName: String,
                      what: String, file: StaticString = #filePath, line: UInt = #line) -> Bool {
        guard let target = button(app, panel, name, file: file, line: line) else { return false }
        let before = watched(app, panel, reading: readingName)
        let (moved, taps) = tap(target) { watched(app, panel, reading: readingName) != before }
        XCTAssertTrue(moved, "\(what) (\(name)) moved nothing in \(taps) taps", file: file, line: line)
        return moved
    }

    /// Taps Check (or Commit) until the level reads solved, at most `maxTaps` taps (a commit after the solve is
    /// refused and changes nothing); true when it does.
    @MainActor
    static func commit(_ app: XCUIApplication, _ panel: Panel, file: StaticString = #filePath,
                       line: UInt = #line) -> Bool {
        guard let target = button(app, panel, panel.commitName, file: file, line: line) else { return false }
        return tap(target) { solvedShown(app, panel) }.done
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
