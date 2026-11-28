// MYCSupport — feature 519 (R02-G22-09) T-R02G2209-004, modelled on feature 509 (`BGSupport`): helpers of the interface
// tests of Mycelium Architect (R02-G22) inside the one app. The namespace is `MYC` (no other UI test uses `MYC`). Every
// launch carries `-vcCandidates` (DebugLaunch: the candidates' catalog entries become available and are registered;
// harmless once the experience is integrated). A fresh start erases the data (`-vcResetData`, so no level is solved),
// skips the welcome and opens the experience directly with `-openExperience r02-g22.mycelium-architect`; a relaunch
// (`MYC.reopen`) backgrounds the app first (its save point, the lesson of feature 309), terminates it and starts again
// without the reset, so the stored progress (solved levels, stars, the frontier, the verified winning trace) survives.
//
// The canvas (`session.canvas`) is labelled with the presenter's description (`MyceliumArchitectPresenter.describe`):
// "Mycelium Architect level n. ", the progress (`MyceliumArchitectLevel.progressDescription`, "branch weight …; t of T
// terminals reached; …; a actions left") and ". ", then, when won, "Every terminal was reached and opened.", then the
// teaching sentences (the mode, the band, the goal, the best stars "Best: s of 3 stars" or "Best: not won yet") and,
// while the tutorial shows, "Tutorial: <instruction>". The controls are found by their identifiers
// (`port.identifier(name)`, that is `experience.r02-g22.mycelium-architect.<name>`;
// `MyceliumArchitectControls.identifierNames`): the header text `actions` ("Level n · a of b actions left"), `status`
// ("Ready", "Playing", "Won", "Failed: …"), `failure`, `progress`, `summary` (labelled "Network"), `message`; the
// tutorial's `tutorial` and `dismiss-tutorial` ("Dismiss tutorial", no action spent); `hint`, `hint-text`,
// `explanation` (the failure explanation, its own identifier since feature 519), `band`, `stars`, `goal`;
// the direction row `direction-minus` ("Direction −") / `direction` (value
// `MyceliumArchitectMirror.directionValue`, "direction <compass name>, d of 8"; presentation only) / `direction-plus`
// ("Direction +"); `seed` ("Seed", `root.seed [direction]`, one action; value the direction's words with ", seeded" or
// ", not seeded") and `unseed`; `run` ("Run", `growth.run`, ends the level and spends no action); `undo`, `redo`,
// `next-level` (value "level n + 1" or "no further level open"); `mode`, `campaign`, `daily`, `practice` (value
// "selected" or "not selected"); the stepper `level-picker` (labelled "Level to play"; value "Level n, band b" plus ",
// s of 3 stars" when won; never past the open frontier or below 1) and `play-level`; the replay section: `replay`
// ("Replay best solution", value "level n"), `replay-position` ("Replay: step k of n"), `replay-step` ("Step", value
// "step k of n") and `replay-stop` ("Stop", value "n steps" or "1 step"); the toggle `sound`. A level opens with the
// direction north (`MyceliumArchitectMirror.direction` 0). The controls sit below the canvas in a scroll view; a
// control is scrolled into view before it is used, with slow drags near the left edge. Everything lives in the
// namespace `MYC`, so that nothing collides with the shared helpers of `AppUITestSupport` or the other experiences.
import Foundation
import XCTest

/// Launch arguments, identifiers, level 1's certified plan and helpers of the R02-G22 interface tests.
enum MYC {
    /// One certified action of level 1 in the witness's order (the run follows them).
    enum Step: Equatable {
        /// A seed from the root (`root.seed [direction]`): the direction's raw value (0 north … 7 north-west; the
        /// panel shows "direction <words>, direction + 1 of 8").
        case seed(direction: Int)
    }

    /// The experience's id in the catalog.
    static let experienceID = "r02-g22.mycelium-architect"
    /// The prefix of every identifier of the experience's controls.
    static let prefix = "experience.r02-g22.mycelium-architect."
    /// The debug argument that makes the candidates available (DebugLaunch).
    static let candidates = "-vcCandidates"
    /// A first start with erased data, straight into Mycelium Architect.
    static let fresh = [VC.reset, VC.skipWelcome, candidates, VC.openExperience, experienceID]
    /// A start over the same storage (no reset), straight into Mycelium Architect.
    static let relaunch = [VC.skipWelcome, candidates, VC.openExperience, experienceID]
    /// The longest a single check waits (each test stays under 90 s).
    static let shortWait: TimeInterval = 5
    /// The most drags one reveal makes.
    static let maxDrags = 24
    /// The most taps of a button (Seed, Run or one direction move) one certified step makes, lost taps included.
    static let maxTaps = 3
    /// The most direction moves that bring the panel to any direction (one full turn of the compass).
    static let maxDirectionMoves = 8

    // Level 1, pinned here so the interface tests need no Core import (from
    // docs/games/mycelium-architect/levels/001.witness.json, read on 2026-11-28, which
    // `MyceliumArchitectExperienceCore` certifies as level 1; an app unit test checks them against the Core): budget 9;
    // tutorial on. The panel opens on the direction north (index 0). The certified plan is one action,
    // `seed(direction: 2)` (a filament seeded east from the root); the run follows it. A seed spends one action; the
    // direction choice and the run spend none. The certified win spends one action (three stars) and the stored trace
    // holds the seed and the run (two steps).

    /// The direction the panel opens with (raw value; north).
    static let openingDirection = 0
    /// The raw value of level 1's certified seed direction (east).
    static let levelOneSeedDirection = 2
    /// The compass name of level 1's certified seed direction (`MyceliumArchitectDirection.words`).
    static let levelOneSeedDirectionWords = "east"
    /// The compass names by raw value (`MyceliumArchitectDirection.words`, north … north-west).
    static let directionWords: [String] = [
        "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west",
    ]
    /// Level 1's certified actions in the witness's order; the run follows them.
    static let levelOnePlan: [Step] = [.seed(direction: levelOneSeedDirection)]
    /// Level 1's action budget.
    static let levelOneBudget = 9
    /// The number of level 1's certified actions (each spends an action; the run spends none).
    static var certifiedActionCount: Int { levelOnePlan.count }
    /// The length of the trace stored by the certified win (the actions and the run).
    static var levelOneTraceLength: Int { levelOnePlan.count + 1 }

    /// The canvas phrase of a fresh level 1's budget (nothing spent).
    static let fullBudget = "; 9 actions left"
    /// The canvas phrase of a won level (`MyceliumArchitectPresenter.describe`).
    static let won = "Every terminal was reached and opened."
    /// The `stars` text (and canvas sentence) of a level won with all three stars.
    static let threeStars = "Best: 3 of 3 stars"
    /// The canvas phrase while the tutorial shows.
    static let tutorial = " Tutorial: "
    /// The level picker's value of level 1 once it is won with three stars (band 1).
    static let levelOneThreeStars = "Level 1, band 1, 3 of 3 stars"

    /// The full identifier of the control `name`.
    static func id(_ name: String) -> String { prefix + name }

    /// The `direction` control's value of the direction `direction` (raw value 0 … 7;
    /// `MyceliumArchitectMirror.directionValue`, "direction <words>, d of 8").
    static func directionValue(_ direction: Int) -> String {
        "direction \(directionWords[direction]), \(direction + 1) of 8"
    }

    /// The direction (raw value, 0-based) of a `direction` value "direction <words>, d of 8", or nil.
    static func directionIndex(_ text: String) -> Int? {
        guard text.hasPrefix("direction "), text.hasSuffix(" of 8"),
              let comma = text.range(of: ", ", options: .backwards) else { return nil }
        let middle = text[comma.upperBound...].dropLast(" of 8".count)
        guard !middle.isEmpty, middle.allSatisfy({ $0.isASCII && $0.isNumber }), let d = Int(middle),
              (1...8).contains(d) else { return nil }
        return d - 1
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

    /// The header line `actions` ("Level n · a of b actions left"), or "" when it is not there.
    @MainActor
    static func actionsText(_ app: XCUIApplication) -> String { text(app, "actions") }

    /// The actions left of a header line "Level n · a of b actions left", or nil.
    static func actionsLeft(_ text: String) -> Int? {
        guard let dot = text.range(of: " · ") else { return nil }
        let digits = text[dot.upperBound...].prefix { $0.isASCII && $0.isNumber }
        guard !digits.isEmpty, text[dot.upperBound...].dropFirst(digits.count).hasPrefix(" of ") else { return nil }
        return Int(digits)
    }

    /// Launches the app with `arguments` and waits until Mycelium Architect runs.
    @MainActor
    @discardableResult
    static func open(arguments: [String] = MYC.fresh, file: StaticString = #filePath, line: UInt = #line)
        -> XCUIApplication {
        let app = launchApp(arguments: arguments)
        waitForRunning(app, file: file, line: line)
        return app
    }

    /// Backgrounds `app` (its save point), ends it and opens Mycelium Architect again over the same storage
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
        let second = launchApp(arguments: MYC.relaunch)
        waitForRunning(second, file: file, line: line)
        return second
    }

    /// Waits for the experience route, the canvas labelled with a level and the level picker.
    @MainActor
    private static func waitForRunning(_ app: XCUIApplication, file: StaticString, line: UInt) {
        waitFor(element(app, "vc.route.experience"), timeout: VC.firstWait, file: file, line: line)
        waitFor(canvas(app), timeout: VC.firstWait, file: file, line: line)
        waitFor(control(app, "level-picker"), timeout: VC.wait, "the level picker is there", file: file, line: line)
        XCTAssertTrue(waitForLabel(canvas(app)) { $0.contains("Mycelium Architect level") },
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
        dismiss.tap()
        XCTAssertTrue(waitUntilGone(dismiss, timeout: shortWait), "the tutorial is dismissed", file: file, line: line)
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

    /// The stepper `name` (`level-picker`): the system stepper with the identifier when there is one, else the control
    /// of any type.
    @MainActor
    static func stepper(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        let found = app.steppers.matching(identifier: id(name)).firstMatch
        return found.exists ? found : control(app, name)
    }

    /// The increment (`up`) or decrement button of the stepper `name`: the inner button whose label or identifier
    /// names it, else a button with the suffixed identifier, else nil (the caller taps the end of the row).
    @MainActor
    static func stepperButton(_ app: XCUIApplication, _ name: String, up: Bool) -> XCUIElement? {
        let word = up ? "Increment" : "Decrement"
        let inner = stepper(app, name).buttons
            .matching(NSPredicate(format: "label CONTAINS[c] %@ OR identifier CONTAINS[c] %@", word, word)).firstMatch
        if inner.exists { return inner }
        let suffixed = element(app, id(name) + "-" + word)
        return suffixed.exists ? suffixed : nil
    }

    /// Presses the increment (`up`) or decrement button of the stepper `name` once and waits briefly until its value
    /// changes; returns the value after the press.
    @MainActor
    @discardableResult
    static func press(_ app: XCUIApplication, _ name: String, up: Bool) -> String {
        let control = stepper(app, name)
        let before = control.value as? String ?? ""
        // A restored panel can report a visible button as not hittable (nested scroll views right after a relaunch);
        // a coordinate tap still reaches it, and an unchanged value fails the caller.
        if let button = stepperButton(app, name, up: up) {
            if button.isHittable { button.tap() } else {
                button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            }
        } else {
            control.coordinate(withNormalizedOffset: CGVector(dx: up ? 0.95 : 0.8, dy: 0.5)).tap()
        }
        _ = waitForValue(control, timeout: 2) { $0 != before }
        return control.value as? String ?? ""
    }

    /// Makes sure both buttons of the stepper `name` can be tapped, scrolling the stepper into view when they cannot.
    @MainActor
    private static func ready(_ app: XCUIApplication, _ name: String, file: StaticString, line: UInt) -> Bool {
        let control = stepper(app, name)
        guard control.exists || waitFor(control, timeout: shortWait, "\(name) is there", file: file, line: line)
        else { return false }
        // No scrolling when both stepper buttons can already be tapped (the stepper's own centre can be covered while
        // its buttons are not). Right after a relaunch the restored panel is still being laid out, so the buttons get a
        // bounded moment (at most 5 s, checked every 0.25 s) to become tappable before any scrolling.
        var hittable = false
        var checks = 0
        while !hittable, checks < 20 {
            hittable = (stepperButton(app, name, up: true)?.isHittable ?? false)
                && (stepperButton(app, name, up: false)?.isHittable ?? false)
            if !hittable { usleep(250_000) }
            checks += 1
        }
        return hittable || reveal(app, control, file: file, line: line)
    }

    /// The level number of a level picker value "Level n, band b[, s of 3 stars]", or nil.
    static func pickedLevel(_ text: String) -> Int? {
        guard text.hasPrefix("Level ") else { return nil }
        let rest = text.dropFirst("Level ".count)
        guard let comma = rest.firstIndex(of: ",") else { return nil }
        return Int(rest[rest.startIndex..<comma])
    }

    /// Steps the level picker to `level` (it holds open levels only), at most four presses; returns its value then.
    @MainActor
    @discardableResult
    static func pickLevel(_ app: XCUIApplication, _ level: Int, file: StaticString = #filePath, line: UInt = #line)
        -> String {
        guard ready(app, "level-picker", file: file, line: line) else { return "" }
        let control = stepper(app, "level-picker")
        var current = control.value as? String ?? ""
        var presses = 0
        while let picked = pickedLevel(current), picked != level, presses < 4 {
            let after = press(app, "level-picker", up: picked < level)
            presses += 1
            if after == current { break }   // the frontier or level 1: the picker cannot move further
            current = after
        }
        return current
    }

    /// The direction the panel seeds, read from the `direction` value ("direction <words>, d of 8"), or nil.
    @MainActor
    static func selectedDirection(_ app: XCUIApplication) -> Int? {
        directionIndex(value(app, "direction"))
    }

    /// Brings the panel to the direction `direction` (raw value 0 … 7) with Direction + (presentation only, no action
    /// spent): the `direction` value is read before each tap, and a move counts only when the value moves; a lost tap
    /// is retried within ``maxTaps`` taps per move, and at most ``maxDirectionMoves`` moves are made (one full turn of
    /// the compass). True when the value reads `direction`'s value.
    @MainActor
    @discardableResult
    static func chooseDirection(_ app: XCUIApplication, _ direction: Int, file: StaticString = #filePath,
                                line: UInt = #line) -> Bool {
        let reading = control(app, "direction")
        guard reading.exists || waitFor(reading, timeout: shortWait, "direction is there", file: file, line: line)
        else { return false }
        guard selectedDirection(app) != nil else {
            XCTFail("the direction cannot be read: '\(value(app, "direction"))'", file: file, line: line)
            return false
        }
        guard let plus = shown(app, "direction-plus", file: file, line: line) else { return false }
        let budget: Int = actionsLeft(actionsText(app)) ?? -1
        var moves = 0
        var taps = 0
        while selectedDirection(app) != direction, moves < maxDirectionMoves {
            let before = value(app, "direction")
            var moved = false
            var tries = 0
            while !moved, tries < maxTaps {
                plus.tap()
                tries += 1
                taps += 1
                moved = waitForValue(reading, timeout: shortWait) { $0 != before }
            }
            guard moved else { break }
            moves += 1
        }
        XCTAssertEqual(value(app, "direction"), directionValue(direction),
                       "direction \(directionWords[direction]) is chosen in \(moves) moves (\(taps) taps)",
                       file: file, line: line)
        XCTAssertEqual(actionsLeft(actionsText(app)) ?? -1, budget, "choosing the direction spends no action",
                       file: file, line: line)
        return selectedDirection(app) == direction
    }

    /// Taps `target` until the header's `actions` text changes, within ``maxTaps`` taps: the text is read before and
    /// after each tap, and the press counts only when the text changes with the actions left down by one; a lost tap
    /// (the text and `moved` both unchanged) is retried. True when the action was spent exactly once.
    @MainActor
    private static func spendOne(_ app: XCUIApplication, _ target: XCUIElement, _ what: String,
                                 moved: () -> Bool, file: StaticString, line: UInt) -> Bool {
        let header = control(app, "actions")
        let beforeText = actionsText(app)
        guard let before = actionsLeft(beforeText) else {
            XCTFail("the actions line cannot be read: \(beforeText)", file: file, line: line)
            return false
        }
        var taps = 0
        var afterText = beforeText
        // A tap whose effect already shows elsewhere (`moved`) is never repeated: a second tap would spend again.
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
        let spent = after == before - 1
        XCTAssertTrue(spent, "\(what) spends one action: \(before) → \(after) in \(taps) taps (\(afterText)); "
                      + "message '\(text(app, "message"))'", file: file, line: line)
        return spent
    }

    /// Seeds one pinned direction with the panel: the direction is chosen (read from the `direction` value), then Seed
    /// is pressed, counting only when the header's `actions` text moves with the actions left down by one (a lost tap
    /// is retried within ``maxTaps`` taps, never once Seed's value reads the direction seeded). True when the seed was
    /// spent exactly once and Seed's value reads the direction seeded.
    @MainActor
    @discardableResult
    static func seed(_ app: XCUIApplication, direction: Int, file: StaticString = #filePath, line: UInt = #line)
        -> Bool {
        guard chooseDirection(app, direction, file: file, line: line),
              let button = shown(app, "seed", file: file, line: line) else { return false }
        let words = value(app, "seed")
        let spent = spendOne(app, button, "Seed", moved: { value(app, "seed") != words }, file: file, line: line)
        _ = waitForValue(button, timeout: shortWait) { $0 != words }
        // The direction stays selected while the action is spent (the seed goes to the selected direction).
        XCTAssertEqual(selectedDirection(app), direction, "direction \(directionWords[direction]) stays selected",
                       file: file, line: line)
        let seeded = directionWords[direction] + ", seeded"
        XCTAssertEqual(value(app, "seed"), seeded, "Seed reads the direction seeded", file: file, line: line)
        return spent && value(app, "seed") == seeded
    }

    /// Taps Run (`growth.run`, no action spent) until the `status` text reports the level ended ("Won" or "Failed: …"),
    /// within ``maxTaps`` taps (a tap counts only when the status moves). True when the canvas then reports the win.
    @MainActor
    @discardableResult
    static func run(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) -> Bool {
        guard let target = shown(app, "run", file: file, line: line) else { return false }
        let budget: Int = actionsLeft(actionsText(app)) ?? -1
        let status = control(app, "status")
        var taps = 0
        var ended = false
        while !ended, taps < maxTaps {
            target.tap()
            taps += 1
            ended = waitForLabel(status, timeout: shortWait) { $0 == "Won" || $0.hasPrefix("Failed") }
        }
        XCTAssertTrue(ended, "Run ends the level in \(taps) taps (status \(text(app, "status")))", file: file,
                      line: line)
        XCTAssertEqual(actionsLeft(actionsText(app)) ?? -1, budget, "the run spends no action", file: file,
                       line: line)
        return waitForDescription(app, timeout: VC.wait) { $0.contains(won) }
    }

    /// Plays level 1's certified plan (``levelOnePlan``, then the run) with the panel, in order. Run is pressed only
    /// once every certified action shows in the actions count. True when every action was spent exactly once and the
    /// run won.
    @MainActor
    @discardableResult
    static func playLevelOneSolution(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line)
        -> Bool {
        for step in levelOnePlan {
            switch step {
            case .seed(let direction):
                guard seed(app, direction: direction, file: file, line: line) else { return false }
            }
        }
        XCTAssertEqual(actionsLeft(actionsText(app)), levelOneBudget - certifiedActionCount,
                       "every certified action shows in the actions count before Run", file: file, line: line)
        return run(app, file: file, line: line)
    }

    /// A fresh start, the tutorial dismissed and level 1 won with its certified plan; returns the app after the canvas
    /// reports every terminal reached and the `stars` text reads three stars.
    @MainActor
    @discardableResult
    static func winLevelOne(file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        let app = open(arguments: fresh, file: file, line: line)
        XCTAssertTrue(description(app).contains("Mycelium Architect level 1."),
                      "a fresh start opens level 1: \(description(app))", file: file, line: line)
        XCTAssertTrue(!description(app).contains(won) && description(app).contains(fullBudget),
                      "level 1 starts not won and with its budget whole: \(description(app))",
                      file: file, line: line)
        XCTAssertEqual(actionsText(app), "Level 1 · \(levelOneBudget) of \(levelOneBudget) actions left",
                       "the header shows level 1's whole budget", file: file, line: line)
        XCTAssertEqual(value(app, "direction"), directionValue(openingDirection), "level 1 opens on north",
                       file: file, line: line)
        XCTAssertTrue(description(app).contains(tutorial), "level 1 shows the tutorial: \(description(app))",
                      file: file, line: line)
        dismissTutorialIfShown(app, file: file, line: line)
        XCTAssertTrue(playLevelOneSolution(app, file: file, line: line), "the solution is played",
                      file: file, line: line)
        XCTAssertTrue(waitForDescription(app, timeout: VC.wait) { $0.contains(won) },
                      "the canvas reports every terminal reached: \(description(app))", file: file, line: line)
        XCTAssertEqual(text(app, "status"), "Won", "the status reads Won", file: file, line: line)
        XCTAssertTrue(waitForLabel(control(app, "stars")) { $0 == threeStars },
                      "the stars text reads three stars: \(text(app, "stars"))", file: file, line: line)
        XCTAssertEqual(actionsLeft(actionsText(app)), levelOneBudget - certifiedActionCount,
                       "the certified win spends its \(certifiedActionCount) action", file: file, line: line)
        return app
    }

    /// The position and length of a replay step value "step k of n", or nil.
    static func replayPosition(_ text: String) -> (position: Int, length: Int)? {
        guard text.hasPrefix("step ") else { return nil }
        let parts = text.dropFirst("step ".count).components(separatedBy: " of ")
        guard parts.count == 2, let p = Int(parts[0]), let n = Int(parts[1]) else { return nil }
        return (p, n)
    }

    /// Waits until the label of `target` satisfies `condition`; true when it does.
    @MainActor
    static func waitForLabel(_ target: XCUIElement, timeout: TimeInterval = MYC.shortWait,
                             _ condition: (String) -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while !(target.exists && condition(target.label)), Date() < deadline { usleep(200_000) }
        return target.exists && condition(target.label)
    }

    /// Waits until the value of `target` (as text) satisfies `condition`; true when it does.
    @MainActor
    static func waitForValue(_ target: XCUIElement, timeout: TimeInterval = MYC.shortWait,
                             _ condition: (String) -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        func current() -> String { target.exists ? (target.value as? String ?? "") : "" }
        while !(target.exists && condition(current())), Date() < deadline { usleep(200_000) }
        return target.exists && condition(current())
    }

    /// Waits until the canvas description satisfies `condition`; true when it does.
    @MainActor
    static func waitForDescription(_ app: XCUIApplication, timeout: TimeInterval = MYC.shortWait,
                                   _ condition: (String) -> Bool) -> Bool {
        waitForLabel(canvas(app), timeout: timeout, condition)
    }
}
