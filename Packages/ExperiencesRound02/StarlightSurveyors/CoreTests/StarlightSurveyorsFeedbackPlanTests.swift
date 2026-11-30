// StarlightSurveyorsFeedbackPlanTests — feature 546 (R02-G25-06) T-R02G2506-003 (FR-R02G2506-001, 002, 003, 008;
// SC-R02G2506-001, 002; clarifications Q1, Q2; research R1 … R4). The announcements, haptics and triggers of Starlight
// Surveyors compared exactly: every refusal code's sentence (stage, action, budget, stale, level, generation, locked,
// date, not-whole, step and the default), bare, with the game's `r02-g25.` and with the engine's `action.rule.`
// prefix, and refusals the core itself returns; a scripted session on level 1 (turns, zooms, locks, unlocks, undos,
// redos and refusals, each accepted record followed by the progress tail); several records in one change planning the
// last; one failed commit of each of the five causes — aperture, edge and unfinished within a campaign budget, depth in
// practice mode (budget 24) on a level whose campaign budget is too short for the route, glare on level 36 or 41 —
// with feature 545's explanation, the undo out of it and the redo that fails again; won runs in campaign, daily and
// practice (stars only where awarded, fewer stars after undone detours); level and mode changes with and without the
// tutorial and a reset; glare clauses in the tail and the summary, and the tail with every checkpoint locked; a
// revealed hint; the outcome hold at 0.49 s and 0.5 s; the adjustables' and buttons' values and the summary element of
// clarification Q2; the feedback entry; and 200 seeded steps (8 scripts × 25 from seed 2_556) compared with a plan
// restated here, equal inputs giving equal plans.
//
// Level facts used (the stored witness docs/games/starlight-surveyors/levels/001.witness.json, read 2026-11-29, and the
// kernel's rules): level 1 starts at x 47, y −4, z 56 steps (235°, −20°, 280°) and zoom 10 quarters (2.5×) of the
// zooms 8 and 10 (2×, 2.5×); gimbals x and z turn, y is fixed; budget 9; one checkpoint of one pair (star 1, lens 1).
// Its certified plan is turn x +1, turn z −1, zoom −1, lock (3 turns and zooms); the commit of an opening fails
// `unfinished` (nothing locked). Levels 1 … 3 carry the tutorial; the daily level of 2026-11-29 is 89 (band 5) and of
// 2026-01-01 level 1. Levels 36 and 41 carry bright stars (the glare candidates of feature 545's hint tests).
// Explicit types, plain loops, no nested closure literals; no clock, no wall-clock asserts.
// Feature 547 (R02-G25-07) T-R02G2507-003 (clarification Q5; cases added only): the replay refusals' sentences
// (`no-replay`, `replay-end`, `replay`) bare and prefixed and as the core returns them; a replay of level 1 — its start
// and stop announced like a mode change ("Level 1, band 1, replay." / "… campaign."), each step planned like the action
// it applies, the replayed win claiming no stars — and the sound setting planning nothing.
import Foundation
@testable import StarlightSurveyorsCore
import Testing
import VisualCoreExperience
import VisualCoreSimulation

@Suite struct StarlightSurveyorsFeedbackPlanTests {
    /// The plan under test.
    typealias Plan = StarlightSurveyorsFeedbackPlan
    /// The adapter core.
    typealias Core = StarlightSurveyorsExperienceCore
    /// The kernel's play.
    typealias Play = StarlightSurveyorsPlay

    /// The test seed of the feature.
    static let seed: UInt64 = 2_556

    /// The advice that ends every failure explanation, written here.
    static let advice: String = "Undo the last action or retry the level."

    /// The win's opening sentence, written here.
    static let wonText: String = "Every required star sits inside its lens and the constellations crystallize."

    /// The first tutorial step's instruction with its full stop, as a level announcement says it.
    static let aimText: String = "Aim the observatory: turn a gimbal (Turn X, Y or Z, or drag a ring) or change the "
        + "zoom (Zoom or pinch); the preview shows where each required star lands against its lens."

    // MARK: Helpers

    /// An adapter action of `control` with `values`.
    static func act(_ control: String, _ values: [Double] = []) -> ExperienceAction {
        ExperienceAction(control: control, values: values, step: 0)
    }

    /// Applies `control` with `values` to `core` and returns the result.
    @discardableResult
    static func apply(_ core: inout Core, _ control: String, _ values: [Double] = []) -> ActionResult {
        core.apply(act(control, values))
    }

    /// The control and values of a kernel move.
    static func applyMove(_ core: inout Core, _ move: StarlightSurveyorsMove) -> ActionResult {
        switch move {
        case .turn(let axis, let step):
            return apply(&core, "gimbal.turn", [Double(axis.rawValue), Double(step.rawValue)])
        case .zoom(let step):
            return apply(&core, "zoom.step", [Double(step.rawValue)])
        case .lock:
            return apply(&core, "checkpoint.lock")
        }
    }

    /// Applies an accepted action and returns the plan from before to after; checks it against the restated plan.
    static func step(_ core: inout Core, _ control: String, _ values: [Double] = []) throws -> Plan {
        let old: Core = core
        let result: ActionResult = apply(&core, control, values)
        try #require(result == .accepted, "\(control) \(values) was refused: \(result.code)")
        let plan: Plan = Plan.after(old: old, new: core)
        #expect(plan == restated(old: old, new: core), "\(control) \(values)")
        return plan
    }

    /// Applies a refused action, checks that nothing changed, and returns its plan.
    static func refusal(_ core: inout Core, _ control: String, _ values: [Double] = []) throws -> Plan {
        let old: Core = core
        let result: ActionResult = apply(&core, control, values)
        try #require(result != .accepted, "\(control) \(values) was accepted")
        #expect(core == old)
        return Plan.refused(code: result.code)
    }

    /// A `state` plan of `text` with haptic `selection` and trigger `trigger`.
    static func state(_ text: String, _ trigger: String) -> Plan {
        Plan(text: text, kind: .state, haptic: .selection, trigger: trigger)
    }

    /// A `level` plan of `text`.
    static func level(_ text: String) -> Plan {
        Plan(text: text, kind: .level, haptic: nil, trigger: "level")
    }

    /// A won `outcome` plan of `text` caused by `trigger`.
    static func won(_ text: String, _ trigger: String = "alignment.commit") -> Plan {
        Plan(text: text, kind: .outcome, haptic: .success, trigger: trigger)
    }

    /// A failed `outcome` plan of `text` caused by `trigger`.
    static func failed(_ text: String, _ trigger: String = "alignment.commit") -> Plan {
        Plan(text: text, kind: .outcome, haptic: .warning, trigger: trigger)
    }

    /// The tail on level 1 with the checkpoint open, written here: " i of 1 required stars inside their lenses at
    /// checkpoint 1, 0 of 1 checkpoints locked, committing now would fail, a actions left." (an open checkpoint always
    /// fails the commit as unfinished).
    static func openTail(inside: Int, left: Int) -> String {
        " \(inside) of 1 required stars inside their lenses at checkpoint 1, 0 of 1 checkpoints locked, committing "
            + "now would fail, " + (left == 1 ? "1 action left" : "\(left) actions left") + "."
    }

    /// The tail on level 1 with its checkpoint locked, written here.
    static func lockedTail(wins: Bool, left: Int) -> String {
        " every checkpoint locked, committing now would " + (wins ? "win" : "fail") + ", "
            + (left == 1 ? "1 action left" : "\(left) actions left") + "."
    }

    // MARK: Words restated here

    /// A whole number with a true minus sign for negatives, written here.
    static func number(_ value: Int) -> String {
        value < 0 ? "\u{2212}" + String(-value) : String(value)
    }

    /// An angle of `steps` 5° steps, "−15°", written here.
    static func degrees(_ steps: Int) -> String { number(5 * steps) + "\u{00B0}" }

    /// A zoom of `quarters`, "2.5×", written here.
    static func zoom(_ quarters: Int) -> String {
        let parts: [String] = ["", ".25", ".5", ".75"]
        return String(quarters / 4) + parts[quarters % 4] + "\u{00D7}"
    }

    /// A pose, "x 30°, y −15°, z 0°, zoom 2.5×", written here.
    static func poseWords(_ pose: StarlightSurveyorsPose) -> String {
        "x " + degrees(pose.x) + ", y " + degrees(pose.y) + ", z " + degrees(pose.z) + ", zoom " + zoom(pose.zoom)
    }

    /// The axis letter, written here.
    static func letter(_ axis: StarlightSurveyorsAxis) -> String {
        switch axis {
        case .x: return "x"
        case .y: return "y"
        case .z: return "z"
        }
    }

    /// "setting i of n", written here.
    static func setting(_ play: Play) -> String {
        var place: Int = 0
        for index in 0..<play.level.zooms.count where play.level.zooms[index] == play.pose.zoom { place = index + 1 }
        return "setting \(place) of \(play.level.zooms.count)"
    }

    /// The tutorial instruction of `step` with its full stop, written here; empty for `done`.
    static func tutorialWords(_ step: StarlightSurveyorsTutorialStep) -> String {
        switch step {
        case .aim:
            return aimText
        case .lock:
            return "When every required star of the checkpoint sits inside its lens, press Lock to keep that pose; "
                + "Unlock takes the last lock back — a hint shows what to do next."
        case .commit:
            return "With every checkpoint locked, press Commit. A star behind the near depth or off the viewport, a "
                + "star outside its lens, a bright star glaring through a lens or an unlocked checkpoint fails it: "
                + "undo and try another pose."
        case .done:
            return ""
        }
    }

    /// The cause of `failure`: depth, edge, aperture, glare or unfinished.
    static func cause(_ failure: StarlightSurveyorsFailure?) -> String {
        switch failure {
        case .depth?: return "depth"
        case .edge?: return "edge"
        case .aperture?: return "aperture"
        case .glare?: return "glare"
        case .unfinished?: return "unfinished"
        case nil: return "none"
        }
    }

    /// The level plan of `core`, restated here.
    static func restatedLevel(_ core: Core) -> Plan {
        var mode: String = "campaign"
        switch core.mode {
        case .campaign: mode = "campaign"
        case .practice: mode = "practice"
        case .daily: mode = "daily"
        case .replay: mode = "replay"
        }
        let band: Int = (core.levelNumber - 1) / 20 + 1
        var text: String = "Level \(core.levelNumber), band \(band), " + mode + "."
        if core.tutorial != .done { text += " " + tutorialWords(core.tutorial) }
        return level(text)
    }

    /// The progress tail of `play`, restated here.
    static func restatedTail(_ play: Play) -> String {
        let left: Int = play.level.budget - play.actionsSpent
        let actions: String = left == 1 ? "1 action left" : String(left) + " actions left"
        let verdict: String = play.report.failure == nil ? "win" : "fail"
        guard let preview = play.report.preview else {
            return " every checkpoint locked, committing now would " + verdict + ", " + actions + "."
        }
        var inside: Int = 0
        for pair in preview.pairs where pair.projected && pair.insideViewport && pair.insideLens { inside += 1 }
        var text: String = " " + String(inside) + " of " + String(preview.pairs.count)
            + " required stars inside their lenses at checkpoint " + String(play.locks.count + 1)
        for glare in preview.glare {
            text += ", bright star " + String(glare.star + 1) + " glaring through lens " + String(glare.lens + 1)
        }
        return text + ", " + String(play.locks.count) + " of " + String(play.level.checkpoints.count)
            + " checkpoints locked, committing now would " + verdict + ", " + actions + "."
    }

    /// The plan from `old` to `new`, restated here from clarification Q1 without the plan's helpers.
    static func restated(old: Core, new: Core) -> Plan {
        if old.levelNumber != new.levelNumber || old.mode != new.mode { return restatedLevel(new) }
        let before: [StarlightSurveyorsRecord] = old.play.records
        let after: [StarlightSurveyorsRecord] = new.play.records
        var extended: Bool = old.play.level == new.play.level && after.count > before.count
        if extended {
            for index in 0..<before.count where before[index] != after[index] { extended = false }
        }
        if old.play != new.play && !extended { return restatedLevel(new) }
        if !extended {
            var untouched: Bool = true
            for record in new.play.records {
                switch record.kind {
                case .begin, .dismissTutorial, .pause, .resume, .showResult: break
                default: untouched = false
                }
            }
            let initial: StarlightSurveyorsTutorialStep = new.levelNumber <= 3 ? .aim : .done
            if old.play == new.play && old.tutorial != new.tutorial && new.tutorial == initial
                && new.tutorial != .done && untouched {
                return restatedLevel(new)
            }
            return Plan.none
        }
        var last: StarlightSurveyorsRecord? = nil
        for index in before.count..<after.count {
            switch after[index].kind {
            case .turn, .zoom, .lock, .unlock, .commit, .undo, .redo: last = after[index]
            default: break
            }
        }
        guard let record = last else { return Plan.none }
        var trigger: String = ""
        switch record.kind {
        case .turn: trigger = "gimbal.turn"
        case .zoom: trigger = "zoom.step"
        case .lock: trigger = "checkpoint.lock"
        case .unlock: trigger = "checkpoint.unlock"
        case .commit: trigger = "alignment.commit"
        case .undo: trigger = "play.undo"
        default: trigger = "play.redo"
        }
        let play: Play = new.play
        if play.stage != old.play.stage && play.stage == .won {
            var spent: Int = 0
            for entry in play.records where entry.kind == .turn || entry.kind == .zoom { spent += 1 }
            var text: String = wonText + " Level won spending "
                + (spent == 1 ? "1 turn or zoom" : "\(spent) turns and zooms")
            if new.mode != .practice {
                var certified: Int = 0
                for move in new.certifiedMoves where move != .lock { certified += 1 }
                let stars: Int = spent <= certified ? 3 : (spent <= certified + 2 ? 2 : 1)
                text += ", \(stars) of 3 stars"
            }
            return won(text + ".", trigger)
        }
        if play.stage != old.play.stage && play.stage == .failed {
            var text: String = advice
            if let failure = play.failure {
                let words: String = play.level.failureDescription(failure)
                text = String(words.prefix(1)).uppercased() + String(words.dropFirst()) + ". " + advice
            }
            return failed(text, trigger)
        }
        var head: String = ""
        switch record.kind {
        case .undo: head = "Undone."
        case .redo: head = "Redone."
        case .turn:
            if case .turn(let axis, _)? = record.action {
                head = "Gimbal " + letter(axis) + " turned to " + degrees(play.pose.angle(axis)) + "."
            }
        case .zoom:
            if case .zoom(let direction)? = record.action {
                head = (direction == .up ? "Zoomed in to " : "Zoomed out to ") + zoom(play.pose.zoom) + ", "
                    + setting(play) + "."
            }
        case .lock:
            if let pose = play.locks.last {
                head = "Checkpoint " + String(play.locks.count) + " locked at " + poseWords(pose) + "."
            }
        case .unlock:
            head = "Checkpoint " + String(play.locks.count + 1) + " unlocked."
        default: break
        }
        return state(head + restatedTail(play), trigger)
    }

    /// The refusal plan of `code`, restated here (clarification Q1).
    static func restatedRefusal(_ code: String) -> Plan {
        var bare: String = code
        if bare.hasPrefix("action.rule.") { bare = String(bare.dropFirst(12)) }
        if bare.hasPrefix("r02-g25.") { bare = String(bare.dropFirst(8)) }
        var text: String = "That action is not available now."
        switch bare {
        case "stage": text = "The level is over: undo a failed commit or go to the next level."
        case "action":
            text = "That cannot be done here (a fixed gimbal, gimbal y at its limit, no wider or narrower zoom, every "
                + "checkpoint already locked, none locked), or there is nothing to undo or redo."
        case "budget":
            text = "No actions are left: undo a turn or a zoom, or lock, unlock or commit, which spend nothing."
        case "stale": text = "The play changed before the action arrived."
        case "level", "generation": text = "The next level could not be made."
        case "locked": text = "That level is not open yet, or there is no next open level."
        case "date": text = "That date does not exist."
        case "not-whole": text = "The values must be whole numbers."
        case "step": text = "A turn or a zoom needs a step of one up or one down."
        default: break
        }
        return Plan(text: text, kind: .rejection, haptic: .error, trigger: bare)
    }

    // MARK: Refusals

    @Test func refusalsOfEveryCodeAreOneSentenceBareAndPrefixed() throws {
        let codes: [String] = ["stage", "action", "budget", "stale", "level", "generation", "locked", "date",
                               "not-whole", "step", "newer-schema", "malformed", "witness"]
        let texts: [String] = [
            "The level is over: undo a failed commit or go to the next level.",
            "That cannot be done here (a fixed gimbal, gimbal y at its limit, no wider or narrower zoom, every "
                + "checkpoint already locked, none locked), or there is nothing to undo or redo.",
            "No actions are left: undo a turn or a zoom, or lock, unlock or commit, which spend nothing.",
            "The play changed before the action arrived.",
            "The next level could not be made.",
            "The next level could not be made.",
            "That level is not open yet, or there is no next open level.",
            "That date does not exist.",
            "The values must be whole numbers.",
            "A turn or a zoom needs a step of one up or one down.",
            "That action is not available now.",
            "That action is not available now.",
            "That action is not available now.",
        ]
        #expect(StarlightSurveyorsError.stage.reasonCode == "r02-g25." + codes[0])
        #expect(StarlightSurveyorsError.action("x").reasonCode == "r02-g25." + codes[1])
        #expect(StarlightSurveyorsError.budget.reasonCode == "r02-g25." + codes[2])
        #expect(StarlightSurveyorsError.stale.reasonCode == "r02-g25." + codes[3])
        #expect(StarlightSurveyorsError.level("x").reasonCode == "r02-g25." + codes[4])
        #expect(StarlightSurveyorsError.generation(3).reasonCode == "r02-g25." + codes[5])
        #expect(StarlightSurveyorsExperienceRule.locked == "r02-g25." + codes[6])
        #expect(StarlightSurveyorsExperienceRule.date == "r02-g25." + codes[7])
        #expect(StarlightSurveyorsExperienceRule.notWhole == "r02-g25." + codes[8])
        #expect(StarlightSurveyorsExperienceRule.step == "r02-g25." + codes[9])
        #expect(StarlightSurveyorsError.newerSchema(3).reasonCode == "r02-g25." + codes[10])
        #expect(StarlightSurveyorsError.malformed("x").reasonCode == "r02-g25." + codes[11])
        #expect(StarlightSurveyorsError.witness("x").reasonCode == "r02-g25." + codes[12])
        #expect(Plan.rulePrefix == "action.rule.")
        #expect(Plan.gamePrefix == "r02-g25.")
        #expect(Plan.defaultRefusalText == "That action is not available now.")
        for index in codes.indices {
            let bare: String = codes[index]
            let expected: Plan = Plan(text: texts[index], kind: .rejection, haptic: .error, trigger: bare)
            let spellings: [String] = [bare, "r02-g25." + bare, "action.rule.r02-g25." + bare]
            for code in spellings {
                #expect(Plan.refused(code: code) == expected, "code \(code)")
                #expect(Plan.refusalText(code: code) == texts[index], "text \(code)")
                #expect(Plan.bareCode(code) == bare, "bare \(code)")
                #expect(Self.restatedRefusal(code) == expected, "restated \(code)")
            }
        }
        // The engine's own codes and an empty code keep their spelling and read the default sentence.
        let others: [String] = ["action.out-of-range", "action.unknown-control", ""]
        for code in others {
            #expect(Plan.refused(code: code)
                    == Plan(text: "That action is not available now.", kind: .rejection, haptic: .error,
                            trigger: code))
        }
    }

    @Test func refusalsTheCoreReturnsReadTheirCodes() throws {
        var core: Core = try Core.opening(number: 1)
        let controls: [String] = ["play.undo", "play.redo", "checkpoint.unlock", "gimbal.turn", "zoom.step",
                                  "gimbal.turn", "gimbal.turn", "zoom.step", "level.select", "level.next",
                                  "mode.daily", "mode.daily", "level.select"]
        let values: [[Double]] = [[], [], [], [1, 1], [1], [0, 0], [0.5, 1], [0], [9], [], [2027, 2, 29],
                                  [2026, 4, 31], [1.5]]
        let bare: [String] = ["action", "action", "action", "action", "action", "step", "not-whole", "step",
                              "locked", "locked", "date", "date", "not-whole"]
        for index in controls.indices {
            let plan: Plan = try Self.refusal(&core, controls[index], values[index])
            #expect(plan == Self.restatedRefusal(bare[index]), "\(controls[index]) \(values[index])")
        }
        // Every checkpoint already locked: a second lock is refused.
        _ = try Self.step(&core, "checkpoint.lock")
        #expect(try Self.refusal(&core, "checkpoint.lock") == Self.restatedRefusal("action"))
        // No action left: nine turns spend the budget of 9, a tenth is refused; a lock and the commit still work.
        var spent: Core = try Core.opening(number: 1)
        for _ in 0..<9 { _ = try Self.step(&spent, "gimbal.turn", [0, 1]) }
        #expect(try Self.refusal(&spent, "gimbal.turn", [0, 1]) == Self.restatedRefusal("budget"))
        #expect(try Self.refusal(&spent, "zoom.step", [-1]) == Self.restatedRefusal("budget"))
        // The level is over after a failed commit: a turn and a redo are refused.
        var over: Core = try Core.opening(number: 1)
        _ = try Self.step(&over, "alignment.commit")
        try #require(over.play.stage == .failed)
        #expect(try Self.refusal(&over, "gimbal.turn", [0, 1]) == Self.restatedRefusal("stage"))
        #expect(try Self.refusal(&over, "play.redo") == Self.restatedRefusal("stage"))
    }

    // MARK: A scripted session

    @Test func aScriptedSessionOnLevel1AnnouncesEveryChange() throws {
        var core: Core = try Core.opening(number: 1)
        try #require(core.play.pose == StarlightSurveyorsPose(x: 47, y: -4, z: 56, zoom: 10))
        try #require(core.play.level.zooms == [8, 10] && core.play.actionsLeft == 9)
        try #require(core.play.level.turnable == [.x, .z] && core.play.level.checkpoints.count == 1)
        let openingInside: Int = try #require(Plan.starsInside(core.play)).inside
        // A detour and its undo and redo, then the undo again.
        let up: Plan = try Self.step(&core, "gimbal.turn", [2, 1])
        let upInside: Int = try #require(Plan.starsInside(core.play)).inside
        #expect(up == Self.state("Gimbal z turned to 285\u{00B0}." + Self.openTail(inside: upInside, left: 8),
                                 "gimbal.turn"))
        #expect(try Self.step(&core, "play.undo")
                == Self.state("Undone." + Self.openTail(inside: openingInside, left: 9), "play.undo"))
        #expect(try Self.step(&core, "play.redo")
                == Self.state("Redone." + Self.openTail(inside: upInside, left: 8), "play.redo"))
        #expect(try Self.step(&core, "play.undo")
                == Self.state("Undone." + Self.openTail(inside: openingInside, left: 9), "play.undo"))
        // The certified plan: turn x +1, turn z −1, zoom out, each with its tail.
        let x: Plan = try Self.step(&core, "gimbal.turn", [0, 1])
        let xInside: Int = try #require(Plan.starsInside(core.play)).inside
        #expect(x == Self.state("Gimbal x turned to 240\u{00B0}." + Self.openTail(inside: xInside, left: 8),
                                "gimbal.turn"))
        let z: Plan = try Self.step(&core, "gimbal.turn", [2, -1])
        let zInside: Int = try #require(Plan.starsInside(core.play)).inside
        #expect(z == Self.state("Gimbal z turned to 275\u{00B0}." + Self.openTail(inside: zInside, left: 7),
                                "gimbal.turn"))
        #expect(try Self.step(&core, "zoom.step", [-1])
                == Self.state("Zoomed out to 2\u{00D7}, setting 1 of 2." + Self.openTail(inside: 1, left: 6),
                              "zoom.step"))
        // Zooming in and back out, then the lock, its unlock and the lock again.
        #expect(try Self.step(&core, "zoom.step", [1])
                == Self.state("Zoomed in to 2.5\u{00D7}, setting 2 of 2." + Self.openTail(inside: zInside, left: 5),
                              "zoom.step"))
        #expect(try Self.step(&core, "play.undo")
                == Self.state("Undone." + Self.openTail(inside: 1, left: 6), "play.undo"))
        let locked: Plan = Self.state("Checkpoint 1 locked at x 240\u{00B0}, y \u{2212}20\u{00B0}, z 275\u{00B0}, "
                                      + "zoom 2\u{00D7}." + Self.lockedTail(wins: true, left: 6), "checkpoint.lock")
        #expect(try Self.step(&core, "checkpoint.lock") == locked)
        #expect(try Self.step(&core, "checkpoint.unlock")
                == Self.state("Checkpoint 1 unlocked." + Self.openTail(inside: 1, left: 6), "checkpoint.unlock"))
        #expect(try Self.step(&core, "checkpoint.lock") == locked)
        // Refusals: the fixed gimbal y, no wider zoom (2× is the first setting), a second lock, a step of 0.
        #expect(try Self.refusal(&core, "gimbal.turn", [1, -1]) == Self.restatedRefusal("action"))
        #expect(try Self.refusal(&core, "zoom.step", [-1]) == Self.restatedRefusal("action"))
        #expect(try Self.refusal(&core, "checkpoint.lock") == Self.restatedRefusal("action"))
        #expect(try Self.refusal(&core, "zoom.step", [0]) == Self.restatedRefusal("step"))
        // The commit plans only its outcome: three turns and zooms against the certified three, plus the undone
        // detour and zoom (5 spent): 2 of 3 stars.
        #expect(try Self.step(&core, "alignment.commit")
                == Self.won(Self.wonText + " Level won spending 5 turns and zooms, 2 of 3 stars."))
        // A won play is final: an undo is refused.
        #expect(try Self.refusal(&core, "play.undo") == Self.restatedRefusal("stage"))
        // The next level opens with its tutorial.
        #expect(try Self.step(&core, "level.next") == Self.level("Level 2, band 1, campaign. " + Self.aimText))
    }

    @Test func oneActionLeftIsSingular() throws {
        var core: Core = try Core.opening(number: 1)
        for _ in 0..<7 { _ = try Self.step(&core, "gimbal.turn", [0, 1]) }
        let plan: Plan = try Self.step(&core, "gimbal.turn", [0, 1])
        let inside: Int = try #require(Plan.starsInside(core.play)).inside
        #expect(plan == Self.state("Gimbal x turned to 275\u{00B0}." + Self.openTail(inside: inside, left: 1),
                                   "gimbal.turn"))
        #expect(plan.text?.hasSuffix(", 1 action left.") == true)
        #expect(Plan.actionsLeftWords(1) == "1 action left" && Plan.actionsLeftWords(0) == "0 actions left")
        #expect(Plan.spentWords(1) == "1 turn or zoom" && Plan.spentWords(4) == "4 turns and zooms")
    }

    @Test func severalRecordsInOneChangePlanTheLast() throws {
        let opening: Core = try Core.opening(number: 1)
        // A drag: two turns, then a zoom.
        var drag: Core = opening
        try #require(Self.apply(&drag, "gimbal.turn", [0, 1]) == .accepted)
        try #require(Self.apply(&drag, "gimbal.turn", [2, -1]) == .accepted)
        try #require(Self.apply(&drag, "zoom.step", [-1]) == .accepted)
        #expect(Plan.after(old: opening, new: drag)
                == Self.state("Zoomed out to 2\u{00D7}, setting 1 of 2." + Self.openTail(inside: 1, left: 6),
                              "zoom.step"))
        #expect(Plan.after(old: opening, new: drag) == Self.restated(old: opening, new: drag))
        // A turn and a lock: the lock.
        var both: Core = drag
        try #require(Self.apply(&both, "checkpoint.lock") == .accepted)
        #expect(Plan.after(old: opening, new: both).trigger == "checkpoint.lock")
        #expect(Plan.after(old: opening, new: both) == Self.restated(old: opening, new: both))
        // A lock and its undo in one change: the undo.
        var undone: Core = both
        try #require(Self.apply(&undone, "play.undo") == .accepted)
        #expect(Plan.after(old: drag, new: undone)
                == Self.state("Undone." + Self.openTail(inside: 1, left: 6), "play.undo"))
    }

    // MARK: Failures

    /// The first route found by a breadth-first walk over poses from `play`'s pose (the solver's turns, then its zooms
    /// unless `turnsOnly`; at most `limit` steps) to a pose where locking the next checkpoint makes the report name a
    /// failure of `shape`; nil when none.
    static func aimedRoute(_ play: Play, shape: String, limit: Int, turnsOnly: Bool) -> [StarlightSurveyorsMove]? {
        let level: StarlightSurveyorsLevel = play.level
        let puzzle: StarlightSurveyorsPuzzle = StarlightSurveyorsPuzzle(level: level)
        var steps: [StarlightSurveyorsMove] = []
        for move in StarlightSurveyorsSolver.steps {
            if turnsOnly, case .zoom = move { continue }
            steps.append(move)
        }
        var routes: [StarlightSurveyorsPose: [StarlightSurveyorsMove]] = [play.pose: []]
        var layer: [StarlightSurveyorsPose] = [play.pose]
        var depth: Int = 0
        while !layer.isEmpty {
            var next: [StarlightSurveyorsPose] = []
            for pose in layer {
                var locks: [StarlightSurveyorsPose] = play.locks
                locks.append(pose)
                let failure: StarlightSurveyorsFailure? =
                    StarlightSurveyorsSky.report(level, pose: pose, locks: locks).failure
                if cause(failure) == shape { return routes[pose] }
                if depth >= limit { continue }
                let route: [StarlightSurveyorsMove] = routes[pose] ?? []
                for move in steps {
                    guard let reached = StarlightSurveyorsSolver.stepped(puzzle, pose, move) else { continue }
                    if routes[reached] != nil { continue }
                    var longer: [StarlightSurveyorsMove] = route
                    longer.append(move)
                    routes[reached] = longer
                    next.append(reached)
                }
            }
            layer = next
            depth += 1
        }
        return nil
    }

    /// A core brought, through the adapter, to a lock whose commit fails with `shape`, and whether practice mode was
    /// needed: unfinished — the opening of level 1; depth — the first level (1 … 100) whose shortest turn route exceeds
    /// its campaign budget but fits practice's 24, played in practice mode; glare — level 36 or 41; edge and aperture —
    /// the first level whose route of turns and zooms fits min(8, its budget). Nil when none.
    static func failingCore(_ shape: String) throws -> Core? {
        if shape == "unfinished" { return try Core.opening(number: 1) }
        var candidates: [Int] = []
        if shape == "glare" {
            candidates = [36, 41]
        } else {
            for number in 1...100 { candidates.append(number) }
        }
        for number in candidates {
            var core: Core = try Core.opening(number: number)
            let route: [StarlightSurveyorsMove]?
            if shape == "depth" {
                route = aimedRoute(core.play, shape: shape, limit: 24, turnsOnly: true)
                guard let found = route, found.count > core.play.actionsLeft else { continue }
                try #require(apply(&core, "mode.practice") == .accepted)
            } else {
                route = aimedRoute(core.play, shape: shape, limit: min(8, core.play.actionsLeft), turnsOnly: false)
            }
            guard let moves = route else { continue }
            for move in moves { try #require(applyMove(&core, move) == .accepted, "level \(number) \(move)") }
            try #require(apply(&core, "checkpoint.lock") == .accepted)
            return core
        }
        return nil
    }

    @Test(arguments: ["aperture", "edge", "unfinished", "depth", "glare"])
    func failedCommitsOfEveryCauseAnnounceTheExplanation(shape: String) throws {
        var core: Core = try #require(try Self.failingCore(shape), "no catalog route fails with \(shape)")
        if shape == "depth" { #expect(core.mode == .practice && core.play.level.budget == 24) }
        if shape != "depth" { #expect(core.mode == .campaign) }
        let failure: StarlightSurveyorsFailure = try #require(core.play.report.failure)
        #expect(Self.cause(failure) == shape)
        let words: String = core.play.level.failureDescription(failure)
        let explanation: String = String(words.prefix(1)).uppercased() + String(words.dropFirst()) + ". " + Self.advice
        let committed: Plan = try Self.step(&core, "alignment.commit")
        #expect(core.play.stage == .failed && core.play.failure == failure)
        #expect(committed == Self.failed(explanation), "\(shape)")
        #expect(committed.text == core.failureExplanation?.text)
        if shape == "unfinished" {
            #expect(committed.text == "Checkpoint 1 not locked: 0 of 1 locked. " + Self.advice)
        }
        // An undo out of the failed commit returns to playing: a state with the progress.
        let undo: Plan = try Self.step(&core, "play.undo")
        #expect(undo == Self.state("Undone." + Self.restatedTail(core.play), "play.undo"))
        #expect(undo.text?.contains("committing now would fail") == true)
        // The redo commits again to the same failure: the outcome again, from the redo.
        let redo: Plan = try Self.step(&core, "play.redo")
        #expect(redo == Self.failed(explanation, "play.redo"))
    }

    // MARK: Wins

    @Test func wonPlaysInEveryModeNameTheTurnsAndZoomsAndStarsWhereAwarded() throws {
        let opening: Core = try Core.opening(number: 1)
        let modes: [String] = ["mode.campaign", "mode.practice", "mode.daily"]
        let modeValues: [[Double]] = [[], [], [2026, 1, 1]]
        let texts: [String] = [
            Self.wonText + " Level won spending 3 turns and zooms, 3 of 3 stars.",
            Self.wonText + " Level won spending 3 turns and zooms.",
            Self.wonText + " Level won spending 3 turns and zooms, 3 of 3 stars.",
        ]
        let plan: [String] = ["gimbal.turn", "gimbal.turn", "zoom.step", "checkpoint.lock"]
        let planValues: [[Double]] = [[0, 1], [2, -1], [-1], []]
        for index in modes.indices {
            var core: Core = opening
            try #require(Self.apply(&core, modes[index], modeValues[index]) == .accepted)
            try #require(core.levelNumber == 1)
            for move in plan.indices { _ = try Self.step(&core, plan[move], planValues[move]) }
            #expect(try Self.step(&core, "alignment.commit") == Self.won(texts[index]), "\(modes[index])")
        }
        // Undone detours count: one detour gives 4 turns and zooms and 2 stars, three give 6 and 1 star.
        let detours: [Int] = [1, 3]
        let detourTexts: [String] = [
            Self.wonText + " Level won spending 4 turns and zooms, 2 of 3 stars.",
            Self.wonText + " Level won spending 6 turns and zooms, 1 of 3 stars.",
        ]
        for index in detours.indices {
            var core: Core = opening
            for _ in 0..<detours[index] {
                _ = try Self.step(&core, "gimbal.turn", [2, 1])
                _ = try Self.step(&core, "play.undo")
            }
            for move in plan.indices { _ = try Self.step(&core, plan[move], planValues[move]) }
            #expect(try Self.step(&core, "alignment.commit") == Self.won(detourTexts[index]))
        }
    }

    // MARK: Level and mode changes

    @Test func levelAndModeChangesAnnounceTheLevelBandModeAndTutorial() throws {
        var core: Core = try Core.opening(number: 1)
        #expect(try Self.step(&core, "mode.practice") == Self.level("Level 1, band 1, practice. " + Self.aimText))
        #expect(try Self.step(&core, "mode.campaign") == Self.level("Level 1, band 1, campaign. " + Self.aimText))
        #expect(StarlightSurveyorsProgress.dailyLevel(year: 2026, month: 11, day: 29) == 89)
        #expect(try Self.step(&core, "mode.daily", [2026, 11, 29]) == Self.level("Level 89, band 5, daily."))
        #expect(try Self.step(&core, "mode.practice") == Self.level("Level 89, band 5, practice."))
        #expect(try Self.step(&core, "level.select", [1])
                == Self.level("Level 1, band 1, campaign. " + Self.aimText))
        // A turn moves the tutorial to its lock step; a later level change shows the new level's first step.
        _ = try Self.step(&core, "gimbal.turn", [0, 1])
        #expect(core.tutorial == .lock)
        #expect(try Self.step(&core, "mode.practice") == Self.level("Level 1, band 1, practice. " + Self.aimText))
        // Dismissing the tutorial plans nothing; reopening the untouched play shows it again (case 3).
        #expect(try Self.step(&core, "mode.campaign") == Self.level("Level 1, band 1, campaign. " + Self.aimText))
        #expect(try Self.step(&core, "tutorial.dismiss") == Plan.none)
        #expect(core.tutorial == .done)
        #expect(try Self.step(&core, "mode.campaign") == Self.level("Level 1, band 1, campaign. " + Self.aimText))
        // A reset of a played core reopens the level.
        _ = try Self.step(&core, "gimbal.turn", [0, 1])
        let played: Core = core
        core.reset()
        #expect(Plan.after(old: played, new: core) == Self.level("Level 1, band 1, campaign. " + Self.aimText))
        #expect(Plan.after(old: played, new: core) == Self.restated(old: played, new: core))
        // A level without the tutorial: no instruction.
        var four: Core = try Core.opening(number: 4)
        #expect(try Self.step(&four, "mode.practice") == Self.level("Level 4, band 1, practice."))
        #expect(Plan.modeName(.campaign) == "campaign")
        #expect(Plan.modeName(.practice) == "practice")
        #expect(Plan.modeName(.daily(level: 89)) == "daily")
    }

    // MARK: Glare and the locked tail

    /// The opening of level 36 or 41 brought by the shortest route of turns and zooms within its budget to a pose
    /// where the preview names a glare entry; nil when neither has one.
    static func glaringCore() throws -> Core? {
        let numbers: [Int] = [36, 41]
        for number in numbers {
            var core: Core = try Core.opening(number: number)
            let level: StarlightSurveyorsLevel = core.play.level
            let puzzle: StarlightSurveyorsPuzzle = StarlightSurveyorsPuzzle(level: level)
            var routes: [StarlightSurveyorsPose: [StarlightSurveyorsMove]] = [core.play.pose: []]
            var layer: [StarlightSurveyorsPose] = [core.play.pose]
            var found: [StarlightSurveyorsMove]? = nil
            var depth: Int = 0
            while found == nil && !layer.isEmpty && depth <= core.play.actionsLeft {
                var next: [StarlightSurveyorsPose] = []
                for pose in layer where found == nil {
                    let report: StarlightSurveyorsReport = StarlightSurveyorsSky.report(level, pose: pose, locks: [])
                    if let preview = report.preview, !preview.glare.isEmpty {
                        found = routes[pose]
                        break
                    }
                    let route: [StarlightSurveyorsMove] = routes[pose] ?? []
                    for move in StarlightSurveyorsSolver.steps {
                        guard let reached = StarlightSurveyorsSolver.stepped(puzzle, pose, move) else { continue }
                        if routes[reached] != nil { continue }
                        var longer: [StarlightSurveyorsMove] = route
                        longer.append(move)
                        routes[reached] = longer
                        next.append(reached)
                    }
                }
                layer = next
                depth += 1
            }
            guard let moves = found else { continue }
            for move in moves { try #require(applyMove(&core, move) == .accepted) }
            return core
        }
        return nil
    }

    @Test func glareClausesFollowTheStarCountInTheTailAndTheSummary() throws {
        let core: Core = try #require(try Self.glaringCore(), "no glaring pose on level 36 or 41")
        let preview: StarlightSurveyorsCheckpointReport = try #require(core.play.report.preview)
        try #require(!preview.glare.isEmpty)
        let stars: (inside: Int, total: Int, checkpoint: Int) = try #require(Plan.starsInside(core.play))
        var clauses: String = ""
        var sentences: String = ""
        for glare in preview.glare {
            clauses += ", bright star \(glare.star + 1) glaring through lens \(glare.lens + 1)"
            sentences += " Bright star \(glare.star + 1) glares through lens \(glare.lens + 1)."
        }
        let left: Int = core.play.actionsLeft
        let expected: String = " \(stars.inside) of \(stars.total) required stars inside their lenses at checkpoint 1"
            + clauses + ", 0 of \(core.play.level.checkpoints.count) checkpoints locked, committing now would fail, "
            + (left == 1 ? "1 action left" : "\(left) actions left") + "."
        #expect(Plan.progressTail(core.play) == expected)
        #expect(Plan.progressTail(core.play) == Self.restatedTail(core.play))
        #expect(stars.checkpoint == 1 && stars.total == preview.pairs.count)
        let summary: String = Plan.summaryText(core: core)
        #expect(summary.contains(" Checkpoint 1: \(stars.inside) of \(stars.total) required stars inside their lenses."
                                 + sentences + " Level \(core.levelNumber), band \(core.band)."))
    }

    @Test func theTailWithEveryCheckpointLockedSaysSo() throws {
        var core: Core = try Core.opening(number: 1)
        _ = try Self.step(&core, "checkpoint.lock")
        #expect(Plan.starsInside(core.play) == nil)
        #expect(Plan.progressTail(core.play) == Self.lockedTail(wins: false, left: 9))
        #expect(Plan.progressTail(core.play) == Self.restatedTail(core.play))
    }

    // MARK: Nothing to say

    @Test func presentationAndAnUnchangedCorePlanNothing() throws {
        var core: Core = try Core.opening(number: 1)
        #expect(Plan.after(old: core, new: core) == Plan.none)
        _ = try Self.step(&core, "gimbal.turn", [0, 1])
        var view: Core = core
        view.setPreview([.turn(.x, .up)])
        view.grab(.z)
        view.inspect(.lens(0))
        view.setOrbit(StarlightSurveyorsViewOrbit.authored)
        view.resetView()
        view.setQualityTier(2)
        view.noteShown(time: 3)
        #expect(Plan.after(old: core, new: view) == Plan.none)
        #expect(Plan.none == Plan(text: nil, kind: nil, haptic: nil, trigger: ""))
    }

    @Test func aRevealedHintIsAStateWithoutHaptic() throws {
        #expect(Plan.hint(text: "Turn gimbal x up")
                == Plan(text: "Turn gimbal x up", kind: .state, haptic: nil, trigger: "hint"))
        #expect(Plan.hintTrigger == "hint" && Plan.levelTrigger == "level")
        let core: Core = try Core.opening(number: 1)
        let hint: StarlightSurveyorsHint = try #require(core.hint(level: 3))
        let plan: Plan = Plan.hint(text: hint.text)
        #expect(plan.text == hint.text && plan.kind == .state && plan.haptic == nil && plan.trigger == "hint")
    }

    // MARK: The outcome hold and the log

    @Test func aStateOrRejectionWithinHalfASecondOfAnOutcomeIsNotSpoken() {
        #expect(Plan.outcomeHold == 0.5)
        let quiet: [AnnouncementKind] = [.state, .rejection]
        for kind in quiet {
            #expect(!Plan.speaks(kind, at: 0.49, lastOutcomeAt: 0), "\(kind) at 0.49 s")
            #expect(Plan.speaks(kind, at: 0.5, lastOutcomeAt: 0), "\(kind) at 0.5 s")
            #expect(!Plan.speaks(kind, at: 10.49, lastOutcomeAt: 10), "\(kind) at 10.49 s")
            #expect(Plan.speaks(kind, at: 10.5, lastOutcomeAt: 10), "\(kind) at 10.5 s")
            #expect(!Plan.speaks(kind, at: 10, lastOutcomeAt: 10), "\(kind) at once")
            #expect(Plan.speaks(kind, at: 0, lastOutcomeAt: nil), "\(kind) with no outcome")
        }
        let loud: [AnnouncementKind] = [.outcome, .level]
        for kind in loud {
            #expect(Plan.speaks(kind, at: 0.1, lastOutcomeAt: 0), "\(kind) at 0.1 s")
            #expect(Plan.speaks(kind, at: 0, lastOutcomeAt: nil), "\(kind) with no outcome")
        }
    }

    @Test func aFeedbackEntryCopiesThePlan() {
        let plans: [Plan] = [Plan.none, Self.state("Undone.", "play.undo"), Plan.refused(code: "r02-g25.budget"),
                             Self.level("Level 4, band 1, campaign."), Plan.hint(text: "Lock the pose")]
        for plan in plans {
            let entry: StarlightSurveyorsFeedbackEntry = StarlightSurveyorsFeedbackEntry(plan)
            #expect(entry.kind == plan.kind && entry.text == plan.text && entry.haptic == plan.haptic
                    && entry.trigger == plan.trigger)
        }
    }

    // MARK: Values and the summary

    @Test func theAdjustablesAndButtonsReadTheirValues() throws {
        var core: Core = try Core.opening(number: 1)
        #expect(Plan.gimbalValue(.x, play: core.play) == "235\u{00B0}")
        #expect(Plan.gimbalValue(.y, play: core.play) == "\u{2212}20\u{00B0}")
        #expect(Plan.gimbalValue(.z, play: core.play) == "280\u{00B0}")
        #expect(Plan.zoomValue(core.play) == "2.5\u{00D7}, setting 2 of 2")
        #expect(Plan.lockValue(core.play) == "0 of 1 checkpoints locked, checkpoint 1 would not pass")
        #expect(Plan.unlockValue(core.play) == "0 of 1 checkpoints locked")
        #expect(Plan.commitValue(core.play) == "would fail: checkpoint 1 not locked: 0 of 1 locked")
        _ = try Self.step(&core, "gimbal.turn", [0, 1])
        _ = try Self.step(&core, "gimbal.turn", [2, -1])
        _ = try Self.step(&core, "zoom.step", [-1])
        #expect(Plan.gimbalValue(.x, play: core.play) == "240\u{00B0}")
        #expect(Plan.zoomValue(core.play) == "2\u{00D7}, setting 1 of 2")
        #expect(Plan.lockValue(core.play) == "0 of 1 checkpoints locked, checkpoint 1 would pass")
        _ = try Self.step(&core, "checkpoint.lock")
        #expect(Plan.lockValue(core.play) == "every checkpoint locked")
        #expect(Plan.unlockValue(core.play) == "1 of 1 checkpoints locked")
        #expect(Plan.commitValue(core.play) == "would win")
        #expect(Plan.availability(true) == "available" && Plan.availability(false) == "not available")
        #expect(Plan.availability(core.play.canUndo) == "available")
        #expect(Plan.availability(core.play.canRedo) == "not available")
        let kinds: [StarlightSurveyorsRecord.Kind] = StarlightSurveyorsRecord.Kind.allCases
        let controls: [String?] = ["gimbal.turn", "zoom.step", "checkpoint.lock", "checkpoint.unlock",
                                   "alignment.commit", "play.undo", "play.redo", nil, nil, nil, nil, nil]
        try #require(kinds.count == controls.count)
        for index in kinds.indices { #expect(Plan.control(of: kinds[index]) == controls[index], "\(kinds[index])") }
    }

    @Test func theSummaryElementReadsActionsProgressVerdictCheckpointAndLevel() throws {
        var core: Core = try Core.opening(number: 1)
        let inside: Int = try #require(Plan.starsInside(core.play)).inside
        #expect(Plan.summaryText(core: core)
                == "9 actions left. Gimbal x at 235\u{00B0}, gimbal z at 280\u{00B0}, zoom 2.5\u{00D7}; checkpoints "
                + "locked 0 of 1. Committing now would fail: checkpoint 1 not locked: 0 of 1 locked. Checkpoint 1: "
                + "\(inside) of 1 required stars inside their lenses. Level 1, band 1.")
        _ = try Self.step(&core, "gimbal.turn", [0, 1])
        _ = try Self.step(&core, "gimbal.turn", [2, -1])
        _ = try Self.step(&core, "zoom.step", [-1])
        _ = try Self.step(&core, "checkpoint.lock")
        #expect(Plan.summaryText(core: core)
                == "6 actions left. Gimbal x at 240\u{00B0}, gimbal z at 275\u{00B0}, zoom 2\u{00D7}; checkpoints "
                + "locked 1 of 1. Committing now would win. Every checkpoint is locked. Level 1, band 1.")
        var spent: Core = try Core.opening(number: 1)
        for _ in 0..<8 { _ = try Self.step(&spent, "gimbal.turn", [0, 1]) }
        #expect(Plan.summaryText(core: spent).hasPrefix("1 action left. Gimbal x at 275\u{00B0}, "))
        var daily: Core = try Core.opening(number: 1)
        try #require(Self.apply(&daily, "mode.daily", [2026, 11, 29]) == .accepted)
        #expect(Plan.summaryText(core: daily).hasSuffix(" Level 89, band 5."))
    }

    // MARK: Seeded scripts

    /// The levels the eight scripts start on, one or two per band.
    static let scriptLevels: [Int] = [1, 14, 27, 40, 53, 66, 79, 92]

    /// The plans of a seeded script of 25 changes from the opening of `number` (seed `seed`): turns of random axes
    /// and directions, zooms, locks, unlocks, commits, undos, redos, steps of 0 and, now and then, a mode change or
    /// the tutorial's dismissal; a won play is reset. Each accepted change's plan is compared with the restated plan
    /// and each refusal's with the restated refusal.
    static func scriptedPlans(number: Int, seed: UInt64) throws -> [Plan] {
        var random: SeededRandom = SeededRandom(seed: seed)
        var core: Core = try Core.opening(number: number)
        var plans: [Plan] = []
        for index in 0..<25 {
            let old: Core = core
            var result: ActionResult = .accepted
            if core.play.stage == .won {
                core.reset()
            } else {
                let pick: Int = random.int(0...11)
                let direction: Double = random.int(0...1) == 0 ? -1 : 1
                switch pick {
                case 0, 1, 2: result = apply(&core, "gimbal.turn", [Double(random.int(0...2)), direction])
                case 3: result = apply(&core, "zoom.step", [direction])
                case 4: result = apply(&core, "checkpoint.lock")
                case 5: result = apply(&core, "checkpoint.unlock")
                case 6: result = apply(&core, "alignment.commit")
                case 7: result = apply(&core, "play.undo")
                case 8: result = apply(&core, "play.redo")
                case 9: result = apply(&core, "gimbal.turn", [Double(random.int(0...2)), 0])
                default:
                    let modes: [String] = ["mode.practice", "mode.campaign", "tutorial.dismiss"]
                    result = apply(&core, modes[random.int(0...2)])
                }
            }
            if result == .accepted {
                let plan: Plan = Plan.after(old: old, new: core)
                #expect(plan == restated(old: old, new: core), "script \(seed) step \(index)")
                #expect(plan == Plan.after(old: old, new: core))
                plans.append(plan)
            } else {
                #expect(core == old, "script \(seed) step \(index): a refusal changed the core")
                let plan: Plan = Plan.refused(code: result.code)
                #expect(plan == restatedRefusal(result.code), "script \(seed) step \(index): \(result.code)")
                plans.append(plan)
            }
        }
        return plans
    }

    // MARK: Replay (feature 547)

    @Test func replayRefusalsHaveTheirSentences() throws {
        let codes: [String] = ["no-replay", "replay-end", "replay"]
        let texts: [String] = ["There is no saved solution to replay for this level.", "The replay is over.",
                               "Stop the replay first."]
        #expect(StarlightSurveyorsExperienceRule.noReplay == "r02-g25." + codes[0])
        #expect(StarlightSurveyorsExperienceRule.replayEnd == "r02-g25." + codes[1])
        #expect(StarlightSurveyorsExperienceRule.replay == "r02-g25." + codes[2])
        for index in codes.indices {
            let bare: String = codes[index]
            let expected: Plan = Plan(text: texts[index], kind: .rejection, haptic: .error, trigger: bare)
            let spellings: [String] = [bare, "r02-g25." + bare, "action.rule.r02-g25." + bare]
            for code in spellings {
                #expect(Plan.refused(code: code) == expected, "code \(code)")
                #expect(Plan.refusalText(code: code) == texts[index], "text \(code)")
                #expect(Plan.bareCode(code) == bare, "bare \(code)")
            }
        }
        #expect(Plan.modeName(.replay(level: 1)) == "replay")
    }

    @Test func aReplayIsAnnouncedLikeTheActionsItAppliesAndClaimsNoStars() throws {
        var core: Core = try Core.opening(number: 1)
        // Outside replay: no saved solution.
        var plain: Core = core
        #expect(try Self.refusal(&plain, "replay.start", [1])
                == Plan(text: "There is no saved solution to replay for this level.", kind: .rejection,
                        haptic: .error, trigger: "no-replay"))
        // Level 1 won by its certified plan, then replayed: the start is a mode change without the tutorial.
        let plan: [String] = ["gimbal.turn", "gimbal.turn", "zoom.step", "checkpoint.lock", "alignment.commit"]
        let planValues: [[Double]] = [[0, 1], [2, -1], [-1], [], []]
        for move in plan.indices { try #require(Self.apply(&core, plan[move], planValues[move]) == .accepted) }
        try #require(core.play.stage == .won && core.canReplay(level: 1))
        #expect(try Self.step(&core, "replay.start", [1]) == Self.level("Level 1, band 1, replay."))
        // Any other control is refused with its sentence; the sound setting plans nothing.
        #expect(try Self.refusal(&core, "gimbal.turn", [0, 1])
                == Plan(text: "Stop the replay first.", kind: .rejection, haptic: .error, trigger: "replay"))
        let silent: Core = core
        try #require(Self.apply(&core, "settings.sound", [1]) == .accepted)
        #expect(Plan.after(old: silent, new: core) == Plan.none)
        // Each step is planned like the action it applies, with its tail.
        let x: Plan = try Self.step(&core, "replay.step")
        let xInside: Int = try #require(Plan.starsInside(core.play)).inside
        #expect(x == Self.state("Gimbal x turned to 240\u{00B0}." + Self.openTail(inside: xInside, left: 8),
                                "gimbal.turn"))
        let z: Plan = try Self.step(&core, "replay.step")
        let zInside: Int = try #require(Plan.starsInside(core.play)).inside
        #expect(z == Self.state("Gimbal z turned to 275\u{00B0}." + Self.openTail(inside: zInside, left: 7),
                                "gimbal.turn"))
        #expect(try Self.step(&core, "replay.step")
                == Self.state("Zoomed out to 2\u{00D7}, setting 1 of 2." + Self.openTail(inside: 1, left: 6),
                              "zoom.step"))
        #expect(try Self.step(&core, "replay.step")
                == Self.state("Checkpoint 1 locked at x 240\u{00B0}, y \u{2212}20\u{00B0}, z 275\u{00B0}, "
                              + "zoom 2\u{00D7}." + Self.lockedTail(wins: true, left: 6), "checkpoint.lock"))
        // The commit step plans the win without stars (replay never awards them).
        let beforeCommit: Core = core
        try #require(Self.apply(&core, "replay.step") == .accepted && core.play.stage == .won)
        #expect(Plan.after(old: beforeCommit, new: core)
                == Self.won(Self.wonText + " Level won spending 3 turns and zooms."))
        // The replay is over; the stop is a mode change back to campaign with the tutorial.
        #expect(try Self.refusal(&core, "replay.step")
                == Plan(text: "The replay is over.", kind: .rejection, haptic: .error, trigger: "replay-end"))
        #expect(try Self.step(&core, "replay.stop") == Self.level("Level 1, band 1, campaign. " + Self.aimText))
        #expect(try Self.refusal(&core, "replay.stop")
                == Plan(text: "There is no saved solution to replay for this level.", kind: .rejection,
                        haptic: .error, trigger: "no-replay"))
    }

    @Test(arguments: [0, 1, 2, 3, 4, 5, 6, 7])
    func seededScriptsMatchTheRestatedPlan(group: Int) throws {
        let seed: UInt64 = Self.seed + UInt64(group)
        let first: [Plan] = try Self.scriptedPlans(number: Self.scriptLevels[group], seed: seed)
        let second: [Plan] = try Self.scriptedPlans(number: Self.scriptLevels[group], seed: seed)
        #expect(first.count == 25)
        #expect(first == second)
        for plan in first {
            // A haptic always comes with its kind: selection for a state, success or warning for an outcome, error
            // for a rejection; a level change has none; nothing to say has no trigger.
            switch plan.kind {
            case .state?: #expect(plan.haptic == .selection && !plan.trigger.isEmpty)
            case .outcome?: #expect(plan.haptic == .success || plan.haptic == .warning)
            case .rejection?: #expect(plan.haptic == .error)
            case .level?: #expect(plan.haptic == nil && plan.trigger == "level")
            case nil: #expect(plan == Plan.none)
            }
        }
    }
}
