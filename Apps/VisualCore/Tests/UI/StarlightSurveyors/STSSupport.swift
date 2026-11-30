// STSSupport — feature 549 (R02-G25-09) T-R02G2509-005 (agent C; FR-R02G2509-001, 002, 007, 008, 009; clarifications
// Q1, Q2; research R1, R2, R8), modelled on feature 539 (`CQSupport`): helpers of the interface tests of Starlight
// Surveyors (R02-G25) inside the one app. The namespace is `STS` (no other UI test uses `STS`; `SS` is Shader Studio's,
// `SSE` Solar System Explorer's, `SC` Starlit Cartouche's). Every launch carries `-vcCandidates` (DebugLaunch: the
// candidates' catalog entries become available and are registered; harmless once the experience is integrated). A
// fresh start erases the data (`-vcResetData`, so no level is solved), skips the welcome and opens the experience
// directly with `-openExperience r02-g25.starlight-surveyors`; a relaunch (`STS.reopen`) backgrounds the app first (its
// save point, the lesson of feature 309), terminates it and starts again without the reset, so the stored progress
// (solved levels, stars, the frontier, the verified winning trace) survives.
//
// The canvas (`session.canvas`) is labelled with the presenter's description (`StarlightSurveyorsPresenter.describe`):
// "Starlight Surveyors level n. ", the progress (`StarlightSurveyorsLevel.progressDescription`, "x at 235°, z at 280°,
// zoom 2.5×; checkpoints locked c of K; actions left a of b") and ". ", then, when won, "Every required star lies
// inside its lens at every checkpoint.", then the teaching sentences (the mode, the band, the goal, the best stars
// "Best: s of 3 stars" or "Best: not won yet") and, while the tutorial shows, "Tutorial: <instruction>". The controls
// are found by their identifiers (`port.identifier(name)`, that is `experience.r02-g25.starlight-surveyors.<name>`;
// `StarlightSurveyorsControls.identifierNames`): the header text `actions` ("Level n: a of b actions left"), `status`
// ("Ready", "Aligning", "Won", "Failed: …"), `failure`, `message`; the tutorial's `dismiss-tutorial` ("Dismiss
// tutorial", no action spent); `band`, `stars`, `goal`; one Turn row per turnable gimbal, built from the templates
// `turn-\(lower)-minus` and `turn-\(lower)-plus` (`gimbal.turn [axis, ∓1]`, one action each; level 1 turns x and z, so
// `turn-x-plus` and `turn-z-minus` are used and no Turn Y row exists) with the adjustable text `gimbal-\(lower)` (value
// the angle, "235°", 5° per step); `zoom-minus` and `zoom-plus` (`zoom.step [∓1]`, one action) with the adjustable text
// `zoom` (value "2.5×, setting 2 of 2"); `lock` (`checkpoint.lock`, no action spent; value "c of K checkpoints locked,
// checkpoint k would pass" or "… would not pass", or "every checkpoint locked") and `unlock` (value "c of K checkpoints
// locked"); `commit` (`alignment.commit`, ends the level and spends no action); `next-level` (value "level n + 1" or
// "no further level open"); `mode`, `campaign`, `daily`, `practice` (value "selected" or "not selected"); the level
// picker as Buttons `level-minus` and `level-plus` (never past the open frontier or below 1) with the text
// `level-picked` (value "Level n, band b" plus ", s of 3 stars" when won) and `play-level`; the replay section:
// `replay` ("Replay best solution", value "level n"), `replay-position` (label "Replay position", value "Step p of n"),
// `replay-step` ("Step", value "step p of n") and `replay-stop` ("Stop replay", value "n steps" or "1 step"); the
// button `sound`. The level description text (`target`, added by this feature) is not relied on. The controls sit below
// the canvas in a scroll view; a control is scrolled into view before it is used, with slow drags near the left edge.
// Only Buttons are pressed (a segmented picker ignores interface-test taps). Everything lives in the namespace `STS`,
// so that nothing collides with the shared helpers of `AppUITestSupport` or the other experiences.
import Foundation
import XCTest

/// Launch arguments, identifiers, level 1's certified plan and helpers of the R02-G25 interface tests.
enum STS {
    /// One certified spending action of level 1 in the witness's order (the lock and the commit follow them): the
    /// button pressed, the adjustable text it moves and that text's value before and after the press.
    struct Move: Equatable {
        /// The name of the button pressed (`turn-x-plus`, `turn-z-minus` or `zoom-minus`).
        let button: String
        /// The name of the adjustable text the press moves (`gimbal-x`, `gimbal-z` or `zoom`).
        let watched: String
        /// The watched value before the press.
        let before: String
        /// The watched value after the press.
        let after: String
        /// The button's words, for failure messages.
        let what: String
    }

    /// The experience's id in the catalog.
    static let experienceID = "r02-g25.starlight-surveyors"
    /// The prefix of every identifier of the experience's controls.
    static let prefix = "experience.r02-g25.starlight-surveyors."
    /// The debug argument that makes the candidates available (DebugLaunch).
    static let candidates = "-vcCandidates"
    /// A first start with erased data, straight into Starlight Surveyors.
    static let fresh = [VC.reset, VC.skipWelcome, candidates, VC.openExperience, experienceID]
    /// A start over the same storage (no reset), straight into Starlight Surveyors.
    static let relaunch = [VC.skipWelcome, candidates, VC.openExperience, experienceID]
    /// The longest a single check waits (each test stays under 90 s).
    static let shortWait: TimeInterval = 5
    /// The most drags one reveal makes.
    static let maxDrags = 24
    /// The most taps of a button (a turn, a zoom, Lock, Commit or a level move) one step makes, lost taps included.
    static let maxTaps = 3

    // Level 1, pinned here so the interface tests need no Core import (from
    // docs/games/starlight-surveyors/levels/001.witness.json, read on 2026-11-30, which
    // `StarlightSurveyorsExperienceCore` certifies as level 1; an app unit test checks them against the Core): budget
    // 9; tutorial on; start pose x 47, y −4, z 56 steps (235°, −20°, 280°), zoom 10 quarters (2.5×) of the settings 8
    // and 10; turnable gimbals x and z; one checkpoint. The certified actions are `turn (x, +1)`, `turn (z, −1)`, `zoom
    // (−1)`, `lock`, `commit`: only the turns and the zoom spend an action (9 → 8 → 7 → 6), so the win spends 3 against
    // a certified length of 3 (three stars), and the stored trace holds the five actions.

    /// Level 1's action budget.
    static let levelOneBudget = 9
    /// Level 1's certified length (the certified plan's turns and zooms; the lock and the commit spend none).
    static let certifiedLength = 3
    /// The length of the trace stored by the certified win (the turns, the zoom, the lock and the commit).
    static let levelOneTraceLength = 5
    /// Level 1's turnable gimbals, in words (the Turn rows the panel shows).
    static let levelOneTurnable = ["x", "z"]
    /// The number of level 1's checkpoints.
    static let levelOneCheckpointCount = 1
    /// Gimbal x at the start of level 1 (47 steps).
    static let startX = "235°"
    /// Gimbal z at the start of level 1 (56 steps).
    static let startZ = "280°"
    /// The zoom at the start of level 1 (10 quarters, the second of the settings 8 and 10).
    static let startZoom = "2.5×, setting 2 of 2"
    /// Level 1's certified spending actions in the witness's order; the lock and the commit follow them.
    static let levelOnePlan: [Move] = [
        Move(button: "turn-x-plus", watched: "gimbal-x", before: startX, after: "240°", what: "Turn X +"),
        Move(button: "turn-z-minus", watched: "gimbal-z", before: startZ, after: "275°", what: "Turn Z −"),
        Move(button: "zoom-minus", watched: "zoom", before: startZoom, after: "2×, setting 1 of 2", what: "Zoom −"),
    ]

    /// The canvas phrase of a fresh level 1's budget (nothing spent).
    static let fullBudget = "; actions left 9 of 9"
    /// The canvas phrase of a won level (`StarlightSurveyorsPresenter.describe`).
    static let won = "Every required star lies inside its lens at every checkpoint."
    /// The `stars` text (and canvas sentence) of a level won with all three stars.
    static let threeStars = "Best: 3 of 3 stars"
    /// The canvas phrase while the tutorial shows.
    static let tutorial = " Tutorial: "
    /// The picked level's value of level 1 once it is won with three stars (band 1).
    static let levelOneThreeStars = "Level 1, band 1, 3 of 3 stars"
    /// Unlock's value once level 1's one checkpoint is locked.
    static let oneLocked = "1 of 1 checkpoints locked"

    /// The full identifier of the control `name`.
    static func id(_ name: String) -> String { prefix + name }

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

    /// Launches the app with `arguments` and waits until Starlight Surveyors runs.
    @MainActor
    @discardableResult
    static func open(arguments: [String] = STS.fresh, file: StaticString = #filePath, line: UInt = #line)
        -> XCUIApplication {
        let app = launchApp(arguments: arguments)
        waitForRunning(app, file: file, line: line)
        return app
    }

    /// Backgrounds `app` (its save point), ends it and opens Starlight Surveyors again over the same storage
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
        let second = launchApp(arguments: STS.relaunch)
        waitForRunning(second, file: file, line: line)
        return second
    }

    /// Waits for the experience route, the canvas labelled with a level and the picked level.
    @MainActor
    private static func waitForRunning(_ app: XCUIApplication, file: StaticString, line: UInt) {
        waitFor(element(app, "vc.route.experience"), timeout: VC.firstWait, file: file, line: line)
        waitFor(canvas(app), timeout: VC.firstWait, file: file, line: line)
        waitFor(control(app, "level-picked"), timeout: VC.wait, "the picked level is there", file: file, line: line)
        XCTAssertTrue(waitForLabel(canvas(app)) { $0.contains("Starlight Surveyors level") },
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

    /// Taps `button` (a coordinate tap when a restored panel reports a visible button as not hittable).
    @MainActor
    private static func tapButton(_ button: XCUIElement) {
        // A restored panel can report a visible button as not hittable (nested scroll views right after a relaunch);
        // a coordinate tap still reaches it, and an unchanged value fails the caller.
        if button.isHittable { button.tap() } else {
            button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
    }

    /// Presses the button `name` until the value of the control `watched` moves, within `tries` taps (at most
    /// ``maxTaps``): the value is read before the first tap and after each, and a tap whose value did not move is
    /// retried (a lost tap); no tap follows once it moved. Returns the watched value after the presses.
    @MainActor
    @discardableResult
    static func press(_ app: XCUIApplication, _ name: String, watching watched: String, tries: Int = STS.maxTaps,
                      wait: TimeInterval = 2, file: StaticString = #filePath, line: UInt = #line) -> String {
        let reading = control(app, watched)
        guard reading.exists || waitFor(reading, timeout: shortWait, "\(watched) is there", file: file, line: line),
              let button = shown(app, name, file: file, line: line) else { return value(app, watched) }
        let before = value(app, watched)
        var taps = 0
        var moved = false
        while !moved, taps < min(max(tries, 1), maxTaps) {
            tapButton(button)
            taps += 1
            moved = waitForValue(reading, timeout: wait) { $0 != before }
        }
        return value(app, watched)
    }

    /// Plays one certified spending action with the panel: the watched value must read `move.before`, then
    /// `move.button` is tapped until the header's `actions` text or the watched value changes, within ``maxTaps``
    /// taps (a lost tap, both unchanged, is retried; a tap whose effect already shows is never repeated: a second turn
    /// or zoom would leave the certified pose). The press counts only when the actions left move from `from` to
    /// `from - 1` and the watched value reads `move.after`. True when the action was spent exactly once.
    @MainActor
    @discardableResult
    static func spend(_ app: XCUIApplication, _ move: Move, from: Int, file: StaticString = #filePath,
                      line: UInt = #line) -> Bool {
        let reading = control(app, move.watched)
        guard reading.exists
                || waitFor(reading, timeout: shortWait, "\(move.watched) is there", file: file, line: line),
              let button = shown(app, move.button, file: file, line: line) else { return false }
        let beforeValue = value(app, move.watched)
        XCTAssertEqual(beforeValue, move.before, "\(move.watched) reads \(move.before) before \(move.what)",
                       file: file, line: line)
        let header = control(app, "actions")
        let beforeText = actionsText(app)
        guard let before = actionsLeft(beforeText) else {
            XCTFail("the actions line cannot be read before \(move.what): \(beforeText)", file: file, line: line)
            return false
        }
        XCTAssertEqual(before, from, "\(move.what) starts with \(from) actions left (\(beforeText))", file: file,
                       line: line)
        var taps = 0
        var afterText = beforeText
        while afterText == beforeText, value(app, move.watched) == beforeValue, taps < maxTaps {
            tapButton(button)
            taps += 1
            _ = waitForLabel(header, timeout: shortWait) { $0 != beforeText }
            afterText = actionsText(app)
        }
        if afterText == beforeText {
            _ = waitForLabel(header, timeout: shortWait) { $0 != beforeText }
            afterText = actionsText(app)
        }
        // The adjustable text can follow the header a moment later.
        _ = waitForValue(reading, timeout: shortWait) { $0 == move.after }
        let afterValue = value(app, move.watched)
        let after = actionsLeft(afterText) ?? before
        XCTAssertEqual(afterValue, move.after, "\(move.what) (\(move.button)) moves \(move.watched) to \(move.after) "
                       + "in \(taps) taps", file: file, line: line)
        let spent = before == from && after == from - 1 && afterValue == move.after
        XCTAssertTrue(spent, "\(move.what) (\(move.button)) spends one action: \(before) → \(after) in \(taps) taps "
                      + "(\(afterText)); message '\(text(app, "message"))'", file: file, line: line)
        return spent
    }

    /// Checks that Lock's value ends "would pass", presses Lock (`checkpoint.lock`, no action spent) until Unlock's
    /// value moves (within ``maxTaps`` taps, never once it moved) and checks that it reads ``oneLocked`` and Lock's
    /// value "every checkpoint locked". True when the checkpoint is locked.
    @MainActor
    @discardableResult
    static func lock(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) -> Bool {
        guard shown(app, "lock", file: file, line: line) != nil else { return false }
        let budget: Int = actionsLeft(actionsText(app)) ?? -1
        XCTAssertTrue(value(app, "lock").hasSuffix("would pass"),
                      "Lock's value ends 'would pass' at the certified pose: '\(value(app, "lock"))'", file: file,
                      line: line)
        XCTAssertEqual(value(app, "unlock"), "0 of \(levelOneCheckpointCount) checkpoints locked",
                       "no checkpoint is locked before Lock", file: file, line: line)
        let after = press(app, "lock", watching: "unlock", file: file, line: line)
        XCTAssertEqual(after, oneLocked, "after Lock, Unlock reads \(oneLocked)", file: file, line: line)
        XCTAssertEqual(value(app, "lock"), "every checkpoint locked", "Lock reads every checkpoint locked",
                       file: file, line: line)
        XCTAssertEqual(actionsLeft(actionsText(app)) ?? -1, budget, "the lock spends no action", file: file,
                       line: line)
        return after == oneLocked
    }

    /// Taps Commit (`alignment.commit`, no action spent) until the `status` text reports the level ended ("Won" or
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

    /// Plays level 1's certified plan (``levelOnePlan``, then the lock and the commit) with the panel, in order: each
    /// turn or zoom counts only when its value reads the certified value and the actions left move down by one from
    /// the expected count (9 → 8, 8 → 7, 7 → 6); no Turn Y or Zoom + press. True when every action was spent exactly
    /// once, the checkpoint locked and the commit won.
    @MainActor
    @discardableResult
    static func playLevelOneSolution(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line)
        -> Bool {
        var left = levelOneBudget
        for move in levelOnePlan {
            guard spend(app, move, from: left, file: file, line: line) else { return false }
            left -= 1
        }
        XCTAssertEqual(actionsLeft(actionsText(app)), levelOneBudget - certifiedLength,
                       "every certified action shows in the actions count before Lock", file: file, line: line)
        guard lock(app, file: file, line: line) else { return false }
        return commit(app, file: file, line: line)
    }

    /// A fresh start, the tutorial dismissed and level 1 won with its certified plan; returns the app after the canvas
    /// reports the win, the `status` text reads "Won" and the `stars` text reads three stars.
    @MainActor
    @discardableResult
    static func winLevelOne(file: StaticString = #filePath, line: UInt = #line) -> XCUIApplication {
        let app = open(arguments: fresh, file: file, line: line)
        XCTAssertTrue(description(app).contains("Starlight Surveyors level 1."),
                      "a fresh start opens level 1: \(description(app))", file: file, line: line)
        XCTAssertTrue(!description(app).contains(won) && description(app).contains(fullBudget),
                      "level 1 starts not won and with its budget whole: \(description(app))",
                      file: file, line: line)
        XCTAssertEqual(actionsText(app), "Level 1: \(levelOneBudget) of \(levelOneBudget) actions left",
                       "the header shows level 1's whole budget", file: file, line: line)
        XCTAssertTrue(description(app).contains(tutorial), "level 1 shows the tutorial: \(description(app))",
                      file: file, line: line)
        // Level 1 turns x and z only: the panel has no Turn Y row.
        XCTAssertFalse(control(app, "turn-y-plus").exists || control(app, "turn-y-minus").exists,
                       "level 1 shows no Turn Y row (turnable \(levelOneTurnable))", file: file, line: line)
        dismissTutorialIfShown(app, file: file, line: line)
        XCTAssertTrue(playLevelOneSolution(app, file: file, line: line), "the solution is played",
                      file: file, line: line)
        XCTAssertTrue(waitForDescription(app, timeout: VC.wait) { $0.contains(won) },
                      "the canvas reports the win: \(description(app))", file: file, line: line)
        XCTAssertEqual(text(app, "status"), "Won", "the status reads Won", file: file, line: line)
        XCTAssertTrue(waitForLabel(control(app, "stars")) { $0 == threeStars },
                      "the stars text reads three stars: \(text(app, "stars"))", file: file, line: line)
        XCTAssertEqual(actionsLeft(actionsText(app)), levelOneBudget - certifiedLength,
                       "the certified win spends its \(certifiedLength) actions", file: file, line: line)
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
    static func waitForLabel(_ target: XCUIElement, timeout: TimeInterval = STS.shortWait,
                             _ condition: (String) -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while !(target.exists && condition(target.label)), Date() < deadline { usleep(200_000) }
        return target.exists && condition(target.label)
    }

    /// Waits until the value of `target` (as text) satisfies `condition`; true when it does.
    @MainActor
    static func waitForValue(_ target: XCUIElement, timeout: TimeInterval = STS.shortWait,
                             _ condition: (String) -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        func current() -> String { target.exists ? (target.value as? String ?? "") : "" }
        while !(target.exists && condition(current())), Date() < deadline { usleep(200_000) }
        return target.exists && condition(current())
    }

    /// Waits until the canvas description satisfies `condition`; true when it does.
    @MainActor
    static func waitForDescription(_ app: XCUIApplication, timeout: TimeInterval = STS.shortWait,
                                   _ condition: (String) -> Bool) -> Bool {
        waitForLabel(canvas(app), timeout: timeout, condition)
    }
}
