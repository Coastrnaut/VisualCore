// CQSupport — feature 539 (R02-G24-09) T-R02G2409-004 (agent C; FR-R02G2409-001, 002; clarifications Q1, Q2),
// modelled on feature 529 (`EROSupport`): helpers of the interface tests of Crystal Quarry (R02-G24) inside the one
// app. The namespace is `CQ` (no other UI test uses `CQ`). Every launch carries `-vcCandidates` (DebugLaunch: the
// candidates' catalog entries become available and are registered; harmless once the experience is integrated). A
// fresh start erases the data (`-vcResetData`, so no level is solved), skips the welcome and opens the experience
// directly with `-openExperience r02-g24.crystal-quarry`; a relaunch (`CQ.reopen`) backgrounds the app first (its save
// point, the lesson of feature 309), terminates it and starts again without the reset, so the stored progress (solved
// levels, stars, the frontier, the verified winning trace) survives.
//
// The canvas (`session.canvas`) is labelled with the presenter's description (`CrystalQuarryPresenter.describe`):
// "Crystal Quarry level n. ", the progress (`CrystalQuarryLevel.progressDescription`, "targets exposed t of T; …; a
// actions left") and ". ", then, when won, "The slate parted and every target gem is exposed.", then the teaching
// sentences (the mode, the band, the goal, the best stars "Best: s of 3 stars" or "Best: not won yet") and, while the
// tutorial shows, "Tutorial: <instruction>". The controls are found by their identifiers (`port.identifier(name)`,
// that is `experience.r02-g24.crystal-quarry.<name>`; `CrystalQuarryControls.identifierNames`): the header text
// `actions` ("Level n: a of b actions left"), `status` ("Ready", "Planning", "Won", "Failed: …"), `failure`, `message`,
// `plan` ("Plan: " and the plan in words); the tutorial's `dismiss-tutorial` ("Dismiss tutorial", no action spent);
// `band`, `stars`, `goal`; the cursor row `column-minus`, `column-plus`, `row-minus`, `row-plus` (presentation only),
// the adjustable texts `column` (value "column c of W, <the cell in words>") and `row` (value "row r of H, <the cell in
// words>"); the plane row `plane-minus`, `plane-plus`, `rotate` and the adjustable text `plane` (value "plane i of P,
// <plane words>"); `split` ("Split", `cell.split [column, row]` on the cursor's cell with the selected plane, one
// action), `lift` ("Lift", `cell.lift [column, row]`, one action); `commit` ("Commit", `quarry.commit`, ends the level
// and spends no action); `next-level` (value "level n + 1" or "no further level open"); `mode`, `campaign`, `daily`,
// `practice` (value "selected" or "not selected"); the level picker as Buttons `level-minus` and `level-plus` (never
// past the open frontier or below 1) with the text `level-picked` (value "Level n, band b" plus ", s of 3 stars" when
// won) and `play-level`; the replay section: `replay` ("Replay best solution", value "level n"), `replay-position`
// (label "Replay position", value "Step p of n"), `replay-step` ("Step", value "step p of n") and `replay-stop` ("Stop
// replay", value "n steps" or "1 step"); the toggle `sound`. A level opens with the cursor on column 1, row 1
// (zero-based (0, 0)) and the level's first plane selected. The controls sit below the canvas in a scroll view; a
// control is scrolled into view before it is used, with slow drags near the left edge. Only Buttons are pressed (a
// segmented picker ignores interface-test taps). Everything lives in the namespace `CQ`, so that nothing collides with
// the shared helpers of `AppUITestSupport` or the other experiences.
import Foundation
import XCTest

/// Launch arguments, identifiers, level 1's certified plan and helpers of the R02-G24 interface tests.
enum CQ {
    /// One certified planning action of level 1 in the witness's order (the commit follows them).
    enum Step: Equatable {
        /// A split of the piece at a cell along the selected plane (`cell.split [column, row]`, zero-based; the panel
        /// counts from 1).
        case split(column: Int, row: Int)
        /// A lift of the piece at a cell (`cell.lift [column, row]`, zero-based).
        case lift(column: Int, row: Int)
    }

    /// The experience's id in the catalog.
    static let experienceID = "r02-g24.crystal-quarry"
    /// The prefix of every identifier of the experience's controls.
    static let prefix = "experience.r02-g24.crystal-quarry."
    /// The debug argument that makes the candidates available (DebugLaunch).
    static let candidates = "-vcCandidates"
    /// A first start with erased data, straight into Crystal Quarry.
    static let fresh = [VC.reset, VC.skipWelcome, candidates, VC.openExperience, experienceID]
    /// A start over the same storage (no reset), straight into Crystal Quarry.
    static let relaunch = [VC.skipWelcome, candidates, VC.openExperience, experienceID]
    /// The longest a single check waits (each test stays under 90 s).
    static let shortWait: TimeInterval = 5
    /// The most drags one reveal makes.
    static let maxDrags = 24
    /// The most taps of a button (a cursor move, Split, Lift, Commit or a level move) one step makes, lost taps
    /// included.
    static let maxTaps = 3

    // Level 1, pinned here so the interface tests need no Core import (from
    // docs/games/crystal-quarry/levels/001.witness.json, read on 2026-11-29, which `CrystalQuarryExperienceCore`
    // certifies as level 1; an app unit test checks them against the Core): a 5 × 4 rock; budget 9; tutorial on; three
    // planes (vertical 2, rising 3, falling 0), the first selected when the level opens. The cursor opens on column 1,
    // row 1 (zero-based (0, 0)). The certified plan is `split (2, 0)` with the default plane, then `lift (2, 0)`, then
    // the commit: a split and a lift on column 3, row 1. A split and a lift spend one action each; the cursor moves and
    // the commit spend none. The certified win spends two actions against a certified count of two (three stars) and
    // the stored trace holds the split, the lift and the commit (three steps).

    /// Level 1's rock width (columns).
    static let rockWidth = 5
    /// Level 1's rock height (rows).
    static let rockHeight = 4
    /// The number of level 1's cleavage planes.
    static let levelOnePlaneCount = 3
    /// The cursor's zero-based column when a level opens.
    static let openingColumn = 0
    /// The cursor's zero-based row when a level opens.
    static let openingRow = 0
    /// The zero-based column of level 1's certified split and lift.
    static let levelOneColumn = 2
    /// The zero-based row of level 1's certified split and lift.
    static let levelOneRow = 0
    /// Level 1's certified planning actions in the witness's order; the commit follows them.
    static let levelOnePlan: [Step] = [.split(column: levelOneColumn, row: levelOneRow),
                                       .lift(column: levelOneColumn, row: levelOneRow)]
    /// Level 1's action budget.
    static let levelOneBudget = 9
    /// Level 1's certified count (the certified plan's spending actions; the commit spends none).
    static let certifiedCount = 2
    /// The length of the trace stored by the certified win (the planning actions and the commit).
    static var levelOneTraceLength: Int { levelOnePlan.count + 1 }

    /// The canvas phrase of a fresh level 1's budget (nothing spent).
    static let fullBudget = "; 9 actions left"
    /// The canvas phrase of a won level (`CrystalQuarryPresenter.describe`).
    static let won = "The slate parted and every target gem is exposed."
    /// The `stars` text (and canvas sentence) of a level won with all three stars.
    static let threeStars = "Best: 3 of 3 stars"
    /// The canvas phrase while the tutorial shows.
    static let tutorial = " Tutorial: "
    /// The picked level's value of level 1 once it is won with three stars (band 1).
    static let levelOneThreeStars = "Level 1, band 1, 3 of 3 stars"

    /// The full identifier of the control `name`.
    static func id(_ name: String) -> String { prefix + name }

    /// The start of the `column` value of the zero-based column `column` ("column c of W, …").
    static func columnPrefix(_ column: Int) -> String { "column \(column + 1) of \(rockWidth)" }

    /// The start of the `row` value of the zero-based row `row` ("row r of H, …").
    static func rowPrefix(_ row: Int) -> String { "row \(row + 1) of \(rockHeight)" }

    /// The start of the `plane` value of the zero-based plane index `index` ("plane i of P, …").
    static func planePrefix(_ index: Int) -> String { "plane \(index + 1) of \(levelOnePlaneCount)" }

    /// The zero-based index of a value "<word> n of N, …" (the `column`, `row` or `plane` value), or nil.
    static func cursorIndex(_ text: String, word: String) -> Int? {
        guard text.hasPrefix(word + " ") else { return nil }
        let rest = text.dropFirst(word.count + 1)
        let digits = rest.prefix { $0.isASCII && $0.isNumber }
        guard !digits.isEmpty, rest.dropFirst(digits.count).hasPrefix(" of "), let n = Int(digits), n >= 1
        else { return nil }
        return n - 1
    }

    /// The control `name`, of any element type.
    @MainActor
    static func control(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        element(app, id(name))
    }

    /// The value of the control `name` as text, or "" when it has none.
    @MainActor
    static func value(_ app: XCUIApplication, _ name: String) -> String {
        control(app, name).value as? String ?? ""
    }

    /// The label of the text `name`, or "" when it is not there.
    @MainActor
    static func text(_ app: XCUIApplication, _ name: String) -> String {
        let found = control(app, name)
        return found.exists ? found.label : ""
    }

    /// The live canvas of the session; its label is the presenter's description.
    @MainActor
    static func canvas(_ app: XCUIApplication) -> XCUIElement {
        element(app, VC.canvas)
    }

    /// The canvas description, or "" when the canvas is not there.
    @MainActor
    static func description(_ app: XCUIApplication) -> String {
        let c = canvas(app)
        return c.exists ? c.label : ""
    }

    /// The header line `actions` ("Level n: a of b actions left"), or "" when it is not there.
    @MainActor
    static func actionsText(_ app: XCUIApplication) -> String { text(app, "actions") }

    /// The actions left of a header line "Level n: a of b actions left", or nil.
    static func actionsLeft(_ text: String) -> Int? {
        guard text.hasPrefix("Level "), let colon = text.range(of: ": ") else { return nil }
        let digits = text[colon.upperBound...].prefix { $0.isASCII && $0.isNumber }
        guard !digits.isEmpty, text[colon.upperBound...].dropFirst(digits.count).hasPrefix(" of ") else { return nil }
        return Int(digits)
    }

    /// Launches the app with `arguments` and waits until Crystal Quarry runs.
    @MainActor
    @discardableResult
    static func open(arguments: [String] = CQ.fresh, file: StaticString = #filePath, line: UInt = #line)
        -> XCUIApplication {
        let app = launchApp(arguments: arguments)
        waitForRunning(app, file: file, line: line)
        return app
    }

    /// Backgrounds `app` (its save point), ends it and opens Crystal Quarry again over the same storage
    /// (``relaunch``, no reset).
    @MainActor
    @discardableResult
    static func reopen(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line)
        -> XCUIApplication {
        // Backgrounding is the app's save point for the open experience's state (as PersistenceUITests ends a run);
        // a bare terminate would lose the win.
        XCUIDevice.shared.press(.home)
        usleep(1_000_000)
        app.terminate()
        let second = launchApp(arguments: CQ.relaunch)
        waitForRunning(second, file: file, line: line)
        return second
    }

    /// Waits for the experience route, the canvas labelled with a level and the picked level.
    @MainActor
    private static func waitForRunning(_ app: XCUIApplication, file: StaticString, line: UInt) {
        waitFor(element(app, "vc.route.experience"), timeout: VC.firstWait, file: file, line: line)
        waitFor(canvas(app), timeout: VC.firstWait, file: file, line: line)
        waitFor(control(app, "level-picked"), timeout: VC.wait, "the picked level is there", file: file, line: line)
        XCTAssertTrue(waitForLabel(canvas(app)) { $0.contains("Crystal Quarry level") },
                      "the canvas is labelled with a level: \(description(app))", file: file, line: line)
    }

    /// Taps `dismiss-tutorial` when the tutorial shows it (a fresh start of level 1 does); nothing otherwise. One
    /// dismissal ends the tutorial (`tutorial.dismiss`); it spends no action.
    @MainActor
    static func dismissTutorialIfShown(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let dismiss = control(app, "dismiss-tutorial")
        guard dismiss.waitForExistence(timeout: 2) else { return }
        guard reveal(app, dismiss, file: file, line: line) else { return }
        let budget: Int = actionsLeft(actionsText(app)) ?? -1
        var taps = 0
        // A lost tap leaves the button in place; it is retried a bounded number of times.
        while dismiss.exists, taps < maxTaps {
            dismiss.tap()
            taps += 1
            if waitUntilGone(dismiss, timeout: shortWait) { break }
        }
        XCTAssertFalse(dismiss.exists, "the tutorial is dismissed in \(taps) taps", file: file, line: line)
        XCTAssertTrue(waitForDescription(app) { !$0.contains(tutorial) },
                      "the canvas no longer reads the tutorial: \(description(app))", file: file, line: line)
        XCTAssertEqual(actionsLeft(actionsText(app)) ?? -1, budget, "dismissing the tutorial spends no action",
                       file: file, line: line)
    }

    /// The scroll view that holds the controls below the canvas.
    @MainActor
    static func controlsList(_ app: XCUIApplication) -> XCUIElement {
        app.scrollViews.containing(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
    }

    /// Whether `target` lies wholly inside the visible controls (or, when taller than them, covers their middle) and
    /// can be tapped.
    @MainActor
    static func isShown(_ app: XCUIApplication, _ target: XCUIElement) -> Bool {
        guard target.exists, target.isHittable else { return false }
        let list = controlsList(app)
        guard list.exists else { return true }
        let visible = list.frame.insetBy(dx: 0, dy: -1), frame = target.frame
        if frame.height >= visible.height { return frame.minY <= visible.midY && frame.maxY >= visible.midY }
        return frame.minY >= visible.minY && frame.maxY <= visible.maxY
    }

    /// Whether `target`'s whole frame lies inside the controls list's visible frame (or the window when there is no
    /// list), whatever its hittability says.
    @MainActor
    static func insideList(_ app: XCUIApplication, _ target: XCUIElement) -> Bool {
        let list = controlsList(app)
        let visible = (list.exists ? list.frame : app.windows.firstMatch.frame).insetBy(dx: 0, dy: -1)
        let frame = target.frame
        return !frame.isEmpty && frame.minY >= visible.minY && frame.maxY <= visible.maxY
    }

    /// One slow drag on the controls near their left edge, with a hold at the end, so the list moves by the drag's
    /// length without a fling. Positive `distance` moves the finger up (shows the controls further down); it is cut to
    /// 85 % of the list's height and raised to 40 points, beyond the scroll view's touch slop.
    @MainActor
    static func drag(_ app: XCUIApplication, by distance: CGFloat) {
        let list = controlsList(app)
        let area = list.exists ? list : app.windows.firstMatch
        let height = max(area.frame.height, 1)
        let size = min(max(abs(distance), 40), height * 0.85)
        let half = size / 2 / height
        let up = distance > 0
        let start = area.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5 + (up ? half : -half)))
            .withOffset(CGVector(dx: 8, dy: 0))
        let end = area.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5 + (up ? -half : half)))
            .withOffset(CGVector(dx: 8, dy: 0))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
    }

    /// Scrolls the controls until `target` is shown, at most ``maxDrags`` drags. Fails the test at the caller's line
    /// when it never is.
    @MainActor
    @discardableResult
    static func reveal(_ app: XCUIApplication, _ target: XCUIElement,
                       file: StaticString = #filePath, line: UInt = #line) -> Bool {
        var drags = 0
        // A drag that leaves the target where it was means the list is at its end: a hittable target is then as far
        // in view as it can be.
        var stuck = false
        while drags < maxDrags, target.exists, !isShown(app, target) {
            let list = controlsList(app)
            let middle = list.exists ? list.frame.midY : app.windows.firstMatch.frame.midY
            let before = target.frame
            var distance = before.midY - middle
            if abs(distance) < 1 { distance = 40 }
            drag(app, by: distance)
            drags += 1
            if target.frame == before {
                stuck = true
                break
            }
        }
        let found = isShown(app, target) || (stuck && target.exists && target.isHittable)
            || (target.exists && insideList(app, target))
        XCTAssertTrue(found, "not reached by scrolling the controls: \(target)", file: file, line: line)
        return found
    }

    /// Waits for the control `name`, scrolls it into view and returns it, or nil when it is not there.
    @MainActor
    static func shown(_ app: XCUIApplication, _ name: String, file: StaticString = #filePath, line: UInt = #line)
        -> XCUIElement? {
        let target = control(app, name)
        // An element already present skips the bounded wait, whose first check costs about a second.
        guard target.exists || waitFor(target, timeout: shortWait, "\(name) is there", file: file, line: line),
              reveal(app, target, file: file, line: line) else { return nil }
        return target
    }

    /// Waits for the control `name`, scrolls it into view and taps it; true when it was tapped.
    @MainActor
    @discardableResult
    static func tap(_ app: XCUIApplication, _ name: String, file: StaticString = #filePath, line: UInt = #line)
        -> Bool {
        guard let target = shown(app, name, file: file, line: line) else { return false }
        target.tap()
        return true
    }

    /// Presses the button `name` until the value of the control `watched` moves, within `tries` taps (at most
    /// ``maxTaps``): the value is read before the first tap and after each, and a tap whose value did not move is
    /// retried (a lost tap); no tap follows once it moved. Returns the watched value after the presses.
    @MainActor
    @discardableResult
    static func press(_ app: XCUIApplication, _ name: String, watching watched: String, tries: Int = CQ.maxTaps,
                      wait: TimeInterval = 2, file: StaticString = #filePath, line: UInt = #line) -> String {
        let reading = control(app, watched)
        guard reading.exists || waitFor(reading, timeout: shortWait, "\(watched) is there", file: file, line: line),
              let button = shown(app, name, file: file, line: line) else { return value(app, watched) }
        let before = value(app, watched)
        var taps = 0
        var moved = false
        while !moved, taps < min(max(tries, 1), maxTaps) {
            // A restored panel can report a visible button as not hittable (nested scroll views right after a
            // relaunch); a coordinate tap still reaches it, and an unchanged value fails the caller.
            if button.isHittable { button.tap() } else {
                button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            }
            taps += 1
            moved = waitForValue(reading, timeout: wait) { $0 != before }
        }
        return value(app, watched)
    }

    /// Moves the cursor with `plusName` (`column-plus` or `row-plus`; presentation only, no action spent) until the
    /// value of `watched` (`column` or `row`) reads the zero-based index `target` ("<word> n of N, …"); each move is
    /// counted only when the value moves (``press(_:_:watching:tries:wait:file:line:)``, at most ``maxTaps`` taps per
    /// move), and at most `limit` moves are made. True when the value reads `target`.
    @MainActor
    @discardableResult
    private static func moveCursor(_ app: XCUIApplication, plus plusName: String, watching watched: String,
                                   word: String, to target: Int, limit: Int, file: StaticString,
                                   line: UInt) -> Bool {
        let reading = control(app, watched)
        guard reading.exists || waitFor(reading, timeout: shortWait, "\(watched) is there", file: file, line: line)
        else { return false }
        guard let start = cursorIndex(value(app, watched), word: word) else {
            XCTFail("the \(word) cannot be read: '\(value(app, watched))'", file: file, line: line)
            return false
        }
        XCTAssertLessThanOrEqual(start, target, "the cursor's \(word) is not past \(target + 1)", file: file,
                                 line: line)
        var moves = 0
        while let current = cursorIndex(value(app, watched), word: word), current < target, moves < limit {
            let before = value(app, watched)
            let after = press(app, plusName, watching: watched, file: file, line: line)
            guard after != before else { break }
            moves += 1
        }
        let reached = cursorIndex(value(app, watched), word: word) == target
        XCTAssertTrue(reached, "the \(word) reads \(target + 1) after \(moves) moves: '\(value(app, watched))'",
                      file: file, line: line)
        return reached
    }

    /// Brings the cursor to the zero-based cell (`column`, `row`) with Column + and Row + (presentation only): Column +
    /// is pressed until the `column` value starts with ``columnPrefix(_:)``, while the `row` value keeps its row; then
    /// Row + until the `row` value starts with ``rowPrefix(_:)`` (no press when the row is already there, as for level
    /// 1's row 1). No action is spent. True when both values read the cell.
    @MainActor
    @discardableResult
    static func moveCursor(_ app: XCUIApplication, column: Int, row: Int, file: StaticString = #filePath,
                           line: UInt = #line) -> Bool {
        let budget: Int = actionsLeft(actionsText(app)) ?? -1
        let startRow = cursorIndex(value(app, "row"), word: "row")
        guard moveCursor(app, plus: "column-plus", watching: "column", word: "column", to: column,
                         limit: rockWidth - 1, file: file, line: line) else { return false }
        XCTAssertEqual(cursorIndex(value(app, "row"), word: "row"), startRow,
                       "Column + leaves the row: '\(value(app, "row"))'", file: file, line: line)
        guard moveCursor(app, plus: "row-plus", watching: "row", word: "row", to: row, limit: rockHeight - 1,
                         file: file, line: line) else { return false }
        XCTAssertTrue(value(app, "column").hasPrefix(columnPrefix(column) + ", "),
                      "the column stays \(column + 1): '\(value(app, "column"))'", file: file, line: line)
        XCTAssertTrue(value(app, "row").hasPrefix(rowPrefix(row) + ", "),
                      "the row reads \(row + 1): '\(value(app, "row"))'", file: file, line: line)
        XCTAssertEqual(actionsLeft(actionsText(app)) ?? -1, budget, "moving the cursor spends no action",
                       file: file, line: line)
        return value(app, "column").hasPrefix(columnPrefix(column) + ", ")
            && value(app, "row").hasPrefix(rowPrefix(row) + ", ")
    }

    /// Taps `target` until the header's `actions` text changes, within ``maxTaps`` taps: the text is read before and
    /// after each tap, and the press counts only when the actions left move from `from` to `from - 1`; a lost tap (the
    /// text and `moved` both unchanged) is retried, never one whose effect already shows. True when the action was
    /// spent exactly once.
    @MainActor
    private static func spendOne(_ app: XCUIApplication, _ target: XCUIElement, _ what: String, from: Int,
                                 moved: () -> Bool, file: StaticString, line: UInt) -> Bool {
        let header = control(app, "actions")
        let beforeText = actionsText(app)
        guard let before = actionsLeft(beforeText) else {
            XCTFail("the actions line cannot be read: \(beforeText)", file: file, line: line)
            return false
        }
        XCTAssertEqual(before, from, "\(what) starts with \(from) actions left (\(beforeText))", file: file,
                       line: line)
        var taps = 0
        var afterText = beforeText
        // A tap whose effect already shows elsewhere (`moved`: the plan in words changed) is never repeated: a second
        // split or lift of the same piece would be refused (or spend again).
        while afterText == beforeText, !moved(), taps < maxTaps {
            target.tap()
            taps += 1
            _ = waitForLabel(header, timeout: shortWait) { $0 != beforeText }
            afterText = actionsText(app)
        }
        if afterText == beforeText {
            _ = waitForLabel(header, timeout: shortWait) { $0 != beforeText }
            afterText = actionsText(app)
        }
        let after = actionsLeft(afterText) ?? before
        let spent = before == from && after == from - 1
        XCTAssertTrue(spent, "\(what) spends one action: \(before) → \(after) in \(taps) taps (\(afterText)); "
                      + "message '\(text(app, "message"))'", file: file, line: line)
        return spent
    }

    /// Plays one pinned planning action with the panel: the cursor is brought to the cell (read from the `column` and
    /// `row` values), then Split or Lift is pressed, counting only when the header's actions left move from `from` to
    /// `from - 1` (a lost tap is retried within ``maxTaps`` taps, never once the `plan` text changed). True when the
    /// action was spent exactly once and the cursor stayed on the cell.
    @MainActor
    @discardableResult
    static func play(_ app: XCUIApplication, _ step: Step, from: Int, file: StaticString = #filePath,
                     line: UInt = #line) -> Bool {
        let parts: (name: String, what: String, column: Int, row: Int)
        switch step {
        case .split(let c, let r): parts = ("split", "Split", c, r)
        case .lift(let c, let r): parts = ("lift", "Lift", c, r)
        }
        let (name, what, column, row) = parts
        guard moveCursor(app, column: column, row: row, file: file, line: line),
              let button = shown(app, name, file: file, line: line) else { return false }
        let plan = text(app, "plan")
        let spent = spendOne(app, button, what, from: from, moved: { text(app, "plan") != plan }, file: file,
                             line: line)
        // The cursor stays on the cell while the action is spent (the action goes to the cursor's cell).
        let stayed = value(app, "column").hasPrefix(columnPrefix(column) + ", ")
            && value(app, "row").hasPrefix(rowPrefix(row) + ", ")
        XCTAssertTrue(stayed, "the cursor stays on column \(column + 1), row \(row + 1)", file: file, line: line)
        return spent
    }

    /// Taps Commit (`quarry.commit`, no action spent) until the `status` text reports the level ended ("Won" or
    /// "Failed: …"), within ``maxTaps`` taps (a tap counts only when the status moves). True when the canvas then
    /// reports the win.
    @MainActor
    @discardableResult
    static func commit(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) -> Bool {
        guard let target = shown(app, "commit", file: file, line: line) else { return false }
        let budget: Int = actionsLeft(actionsText(app)) ?? -1
        let status = control(app, "status")
        var taps = 0
        var ended = false
        while !ended, taps < maxTaps {
            target.tap()
            taps += 1
            ended = waitForLabel(status, timeout: shortWait) { $0 == "Won" || $0.hasPrefix("Failed") }
        }
        XCTAssertTrue(ended, "Commit ends the level in \(taps) taps (status \(text(app, "status")))", file: file,
                      line: line)
        XCTAssertEqual(actionsLeft(actionsText(app)) ?? -1, budget, "the commit spends no action", file: file,
                       line: line)
        return waitForDescription(app, timeout: VC.wait) { $0.contains(won) }
    }

    /// Plays level 1's certified plan (``levelOnePlan``, then the commit) with the panel, in order: the `plane` value
    /// must start "plane 1 of 3" (the default plane; no Plane or Rotate press), each planning action counts only when
    /// the actions left move down by one from the expected count (9 → 8 for the split, 8 → 7 for the lift), and Commit
    /// is pressed only once every certified action shows in the actions count. True when every action was spent
    /// exactly once and the commit won.
    @MainActor
    @discardableResult
    static func playLevelOneSolution(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line)
        -> Bool {
        XCTAssertTrue(value(app, "plane").hasPrefix(planePrefix(0) + ", "),
                      "the level's first plane is selected: '\(value(app, "plane"))'", file: file, line: line)
        var left = levelOneBudget
        for step in levelOnePlan {
            guard play(app, step, from: left, file: file, line: line) else { return false }
            left -= 1
        }
        XCTAssertEqual(actionsLeft(actionsText(app)), levelOneBudget - certifiedCount,
                       "every certified action shows in the actions count before Commit", file: file, line: line)
        return commit(app, file: file, line: line)
    }

    /// A fresh start, the tutorial dismissed and level 1 won with its certified plan; returns the app after the canvas
    /// reports the win, the `status` text reads "Won" and the `stars` text reads three stars.
    @MainActor
    @discardableResult
    static func winLevelOne(file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        let app = open(arguments: fresh, file: file, line: line)
        XCTAssertTrue(description(app).contains("Crystal Quarry level 1."),
                      "a fresh start opens level 1: \(description(app))", file: file, line: line)
        XCTAssertTrue(!description(app).contains(won) && description(app).contains(fullBudget),
                      "level 1 starts not won and with its budget whole: \(description(app))",
                      file: file, line: line)
        XCTAssertEqual(actionsText(app), "Level 1: \(levelOneBudget) of \(levelOneBudget) actions left",
                       "the header shows level 1's whole budget", file: file, line: line)
        XCTAssertTrue(value(app, "column").hasPrefix(columnPrefix(openingColumn) + ", ")
                      && value(app, "row").hasPrefix(rowPrefix(openingRow) + ", "),
                      "level 1 opens with the cursor on column 1, row 1: '\(value(app, "column"))' / "
                      + "'\(value(app, "row"))'", file: file, line: line)
        XCTAssertTrue(description(app).contains(tutorial), "level 1 shows the tutorial: \(description(app))",
                      file: file, line: line)
        dismissTutorialIfShown(app, file: file, line: line)
        XCTAssertTrue(playLevelOneSolution(app, file: file, line: line), "the solution is played",
                      file: file, line: line)
        XCTAssertTrue(waitForDescription(app, timeout: VC.wait) { $0.contains(won) },
                      "the canvas reports the win: \(description(app))", file: file, line: line)
        XCTAssertEqual(text(app, "status"), "Won", "the status reads Won", file: file, line: line)
        XCTAssertTrue(waitForLabel(control(app, "stars")) { $0 == threeStars },
                      "the stars text reads three stars: \(text(app, "stars"))", file: file, line: line)
        XCTAssertEqual(actionsLeft(actionsText(app)), levelOneBudget - certifiedCount,
                       "the certified win spends its \(certifiedCount) actions", file: file, line: line)
        return app
    }

    /// The level number of a picked level value "Level n, band b[, s of 3 stars]", or nil.
    static func pickedLevel(_ text: String) -> Int? {
        guard text.hasPrefix("Level ") else { return nil }
        let rest = text.dropFirst("Level ".count)
        guard let comma = rest.firstIndex(of: ",") else { return nil }
        return Int(rest[rest.startIndex..<comma])
    }

    /// Moves the picked level to `level` with Level - and Level + (it holds open levels only), at most four moves,
    /// each counted only when the `level-picked` value moves; returns its value then.
    @MainActor
    @discardableResult
    static func pickLevel(_ app: XCUIApplication, _ level: Int, file: StaticString = #filePath, line: UInt = #line)
        -> String {
        let reading = control(app, "level-picked")
        guard reading.exists || waitFor(reading, timeout: shortWait, "level-picked is there", file: file, line: line)
        else { return "" }
        var current = value(app, "level-picked")
        var moves = 0
        while let picked = pickedLevel(current), picked != level, moves < 4 {
            let after = press(app, picked < level ? "level-plus" : "level-minus", watching: "level-picked",
                              file: file, line: line)
            moves += 1
            if after == current { break }   // the frontier or level 1: the picker cannot move further
            current = after
        }
        return current
    }

    /// The position and length of a replay step value "step p of n" (`replay-step`) or a position value "Step p of n"
    /// (`replay-position`), or nil.
    static func replayPosition(_ text: String) -> (position: Int, length: Int)? {
        guard text.lowercased().hasPrefix("step ") else { return nil }
        let parts = text.dropFirst("step ".count).components(separatedBy: " of ")
        guard parts.count == 2, let p = Int(parts[0]), let n = Int(parts[1]) else { return nil }
        return (p, n)
    }

    /// Waits until the label of `target` satisfies `condition`; true when it does.
    @MainActor
    static func waitForLabel(_ target: XCUIElement, timeout: TimeInterval = CQ.shortWait,
                             _ condition: (String) -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while !(target.exists && condition(target.label)), Date() < deadline { usleep(200_000) }
        return target.exists && condition(target.label)
    }

    /// Waits until the value of `target` (as text) satisfies `condition`; true when it does.
    @MainActor
    static func waitForValue(_ target: XCUIElement, timeout: TimeInterval = CQ.shortWait,
                             _ condition: (String) -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        func current() -> String { target.exists ? (target.value as? String ?? "") : "" }
        while !(target.exists && condition(current())), Date() < deadline { usleep(200_000) }
        return target.exists && condition(current())
    }

    /// Waits until the canvas description satisfies `condition`; true when it does.
    @MainActor
    static func waitForDescription(_ app: XCUIApplication, timeout: TimeInterval = CQ.shortWait,
                                   _ condition: (String) -> Bool) -> Bool {
        waitForLabel(canvas(app), timeout: timeout, condition)
    }
}
