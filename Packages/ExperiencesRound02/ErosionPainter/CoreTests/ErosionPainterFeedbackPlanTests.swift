// ErosionPainterFeedbackPlanTests — feature 526 (R02-G23-06) T-R02G2306-003 (FR-R02G2306-001, 002, 003, 005;
// SC-R02G2306-002; clarifications Q1, Q2, Q4). The announcements, haptics and triggers of Erosion Painter compared
// exactly: scripted raise, lower, spillway, rain and clear actions, undos and redos on a hand level (each followed by
// the canyon cells on target, the verdict and the actions left); refusals of every code (locked, date, action, budget,
// stage, stale, level, generation, not-whole, epoch and the default), bare and with the engine's `action.rule.`
// prefix, and refusals the core itself returns; won runs in campaign, daily and practice (stars only where awarded);
// failed runs of every failure kind (flood, ridge, drainage, depth) with feature 525's explanation, an undo out of a
// failed run and its redo; level and mode changes with the tutorial instruction; a revealed hint; showing an epoch,
// dismissing the tutorial, presentation changes and an unchanged core plan nothing; equal inputs give equal plans over
// a seeded script (seed 2 526); the summary element of clarification Q4. Mode, tutorial step and certified count are
// feature 525's adapter state on the cores (hand cores built through the adapter's internal initialiser). Level facts
// used: the hand level of feature 521's play tests (4 × 4, the dam (2, 1) at 10 makes the basin (1, 1) a pit so the
// start floods on epoch 1; cut to 7 by a spillway and a lower the canyon cell ends at 2 draining east and the run wins;
// guard 7 fails the ridge, target south the drainage, target 4 the depth); level 1's certified plan is one action and
// levels 1 … 3 carry the tutorial; the daily level of 2026-11-28 is 18. Explicit types, plain loops, no nested closure
// literals; each test well under 10 s; no clock.
// Feature 527 (R02-G23-07) T-R02G2307-003 (clarifications Q2, Q4): the replay refusal codes have their sentences and
// the mode name "replay"; a replay step is announced like the action it applies, replay start and stop like a fresh
// opening, a replayed win claims no stars; the dropped-results sentence for one and for several results.
import Foundation
@testable import ErosionPainterCore
import Testing
import VisualCoreExperience
import VisualCoreSimulation

@Suite struct ErosionPainterFeedbackPlanTests {
    /// The plan under test.
    typealias Plan = ErosionPainterFeedbackPlan
    /// The adapter core.
    typealias Core = ErosionPainterExperienceCore
    /// A level.
    typealias Level = ErosionPainterLevel
    /// A cell.
    typealias Cell = ErosionPainterCell
    /// A kernel action.
    typealias Action = ErosionPainterAction
    /// A neighbour direction.
    typealias Direction = ErosionPainterDirection

    /// The test seed of the feature.
    static let seed: UInt64 = 2_526

    /// The advice that ends every failure explanation.
    static let advice: String = "Undo the last action or retry the level."

    /// The first tutorial step's instruction with its full stop, as a level announcement says it.
    static let shapeText: String = "Shape the land: tap a cell to raise it (choose Lower, Spillway or Rain for other "
        + "changes); the ghost streaks show where the water will run."

    /// The dam cell of the hand level, its canyon cell.
    static let dam: Cell = Cell(column: 2, row: 1)

    /// The hand level of feature 521's play tests: a 4 × 4 board, floor 0, ceiling 20, rows `10 10 10 10`,
    /// `9 8 10 6`, `10 10 10 10`, `20 0 1 10`; the outlet (3, 1); fixed rain on the ridge (0, 1) (guard
    /// `guardHeight`); the basin (1, 1); the canyon (2, 1) (target drain `drain`, target height `target`); drainage
    /// tolerance 0, depth tolerance 1; editable (2, 1), (0, 3), (1, 3) and (2, 3); rain 2, rate 1, capacity 4, 3
    /// epochs, no rain sites (every cell but the outlet and the fixed cloud may take a cloud).
    static func hand(guardHeight: Int = 6, drain: Direction = .east, target: Int = 2,
                     budget: Int = 8) throws(ErosionPainterError) -> Level {
        let heights: [[Int]] = [[10, 10, 10, 10], [9, 8, 10, 6], [10, 10, 10, 10], [20, 0, 1, 10]]
        let editable: [Cell] = [dam, Cell(column: 0, row: 3), Cell(column: 1, row: 3), Cell(column: 2, row: 3)]
        return try Level(id: "hand", seed: 7, difficulty: 1, width: 4, height: 4, heights: heights, floor: 0,
                         ceiling: 20, outlets: [Cell(column: 3, row: 1)],
                         ridges: [ErosionPainterRidge(cell: Cell(column: 0, row: 1), guardHeight: guardHeight)],
                         basin: [Cell(column: 1, row: 1)],
                         canyon: [ErosionPainterCanyonCell(cell: dam, drain: drain, targetHeight: target)],
                         drainageTolerance: 0, depthTolerance: 1, editable: editable, reserve: 4, maxClouds: 1,
                         fixedRain: [Cell(column: 0, row: 1)], rainAmount: 2, erosionRate: 1, capacity: 4, epochs: 3,
                         budget: budget, tutorial: false)
    }

    /// A core playing a fresh play of `level` as level number `number` in `mode` with tutorial step `tutorial` and a
    /// certified plan of `certified` actions (feature 525's adapter state); levels 1 … `number` open.
    static func core(_ level: Level, number: Int = 4, mode: ErosionPainterMode = .campaign,
                     tutorial: ErosionPainterTutorialStep = .done, certified: Int = 1) throws -> Core {
        let play: ErosionPainterPlay = try Core.freshPlay(of: level)
        let plan: [Action] = Array(repeating: Action.lower(dam), count: max(certified, 0))
        var progress: ErosionPainterProgress = ErosionPainterProgress()
        progress.open(through: number)
        let opening: Core.Opening = Core.Opening(play: play, progress: progress, tutorial: tutorial,
                                                 certifiedPlan: plan)
        return Core(levelNumber: number, play: play, progress: progress, mode: mode, tutorial: tutorial,
                    certifiedPlan: plan, openingNumber: number, opening: opening)
    }

    /// Applies `control` with `values` to `core` and returns the result.
    @discardableResult
    static func apply(_ core: inout Core, _ control: String, _ values: [Double] = []) -> ActionResult {
        core.apply(ExperienceAction(control: control, values: values, step: 0))
    }

    /// Applies an accepted action and returns the plan from before to after.
    static func step(_ core: inout Core, _ control: String, _ values: [Double] = []) throws -> Plan {
        let old: Core = core
        let result: ActionResult = apply(&core, control, values)
        try #require(result == .accepted, "\(control) \(values) was refused: \(result.code)")
        return Plan.after(old: old, new: core)
    }

    /// The column and row of `cell` as action values.
    static func values(_ cell: Cell) -> [Double] { [Double(cell.column), Double(cell.row)] }

    /// The adapter control and values of kernel action `action`.
    static func input(_ action: Action) -> (String, [Double]) {
        switch action {
        case .raise(let cell): ("cell.raise", values(cell))
        case .lower(let cell): ("cell.lower", values(cell))
        case .spillway(let cell): ("cell.spillway", values(cell))
        case .rain(let cell): ("cell.rain", values(cell))
        case .clearRain(let cell): ("cell.clear", values(cell))
        case .run: ("erosion.run", [])
        }
    }

    /// A `state` plan of `text` with haptic `selection` and trigger `trigger`.
    static func state(_ text: String, _ trigger: String) -> Plan {
        Plan(text: text, kind: .state, haptic: .selection, trigger: trigger)
    }

    /// A `level` plan of `text`.
    static func level(_ text: String) -> Plan {
        Plan(text: text, kind: .level, haptic: nil, trigger: "level")
    }

    // MARK: Accepted actions

    @Test func arrangementActionsAnnounceTheChangeThenTheProgress() throws {
        var core: Core = try Self.core(try Self.hand())
        let controls: [String] = ["cell.raise", "cell.lower", "cell.rain", "cell.clear", "cell.spillway",
                                  "cell.lower"]
        let cells: [Cell] = [Cell(column: 1, row: 3), Cell(column: 2, row: 3), Cell(column: 1, row: 0),
                             Cell(column: 1, row: 0), Self.dam, Self.dam]
        let expected: [Plan] = [
            Self.state("Raised (1, 3). 0 of 1 canyon cells on target, running now would fail, 7 actions left.",
                       "cell.raise"),
            Self.state("Lowered (2, 3). 0 of 1 canyon cells on target, running now would fail, 6 actions left.",
                       "cell.lower"),
            Self.state("Rain cloud placed at (1, 0). 0 of 1 canyon cells on target, running now would fail, 5 actions "
                           + "left.", "cell.rain"),
            Self.state("Rain cloud cleared from (1, 0). 0 of 1 canyon cells on target, running now would fail, 4 "
                           + "actions left.", "cell.clear"),
            Self.state("Spillway cut at (2, 1). 0 of 1 canyon cells on target, running now would fail, 3 actions "
                           + "left.", "cell.spillway"),
            Self.state("Lowered (2, 1). 1 of 1 canyon cells on target, running now would win, 2 actions left.",
                       "cell.lower"),
        ]
        for index in controls.indices {
            let plan: Plan = try Self.step(&core, controls[index], Self.values(cells[index]))
            #expect(plan == expected[index], "step \(index)")
        }
        let undo: Plan = try Self.step(&core, "play.undo")
        #expect(undo == Self.state("Undone. 0 of 1 canyon cells on target, running now would fail, 3 actions left.",
                                   "play.undo"))
        let redo: Plan = try Self.step(&core, "play.redo")
        #expect(redo == Self.state("Redone. 1 of 1 canyon cells on target, running now would win, 2 actions left.",
                                   "play.redo"))
        let won: Plan = try Self.step(&core, "erosion.run")
        #expect(won == Plan(text: "The water carves the target canyon. Level won spending 6 actions, 1 of 3 stars.",
                            kind: .outcome, haptic: .success, trigger: "erosion.run"))
    }

    @Test func oneActionLeftIsSingular() throws {
        var core: Core = try Self.core(try Self.hand(budget: 2))
        #expect(try Self.step(&core, "cell.spillway", Self.values(Self.dam))
                == Self.state("Spillway cut at (2, 1). 0 of 1 canyon cells on target, running now would fail, 1 "
                                  + "action left.", "cell.spillway"))
        #expect(try Self.step(&core, "cell.lower", Self.values(Self.dam))
                == Self.state("Lowered (2, 1). 1 of 1 canyon cells on target, running now would win, 0 actions left.",
                              "cell.lower"))
    }

    @Test func severalPlayerRecordsSayTheProgressAloneWithTheLastControl() throws {
        let old: Core = try Self.core(try Self.hand())
        var new: Core = old
        Self.apply(&new, "cell.spillway", Self.values(Self.dam))
        Self.apply(&new, "cell.lower", Self.values(Self.dam))
        #expect(Plan.after(old: old, new: new)
                == Self.state("1 of 1 canyon cells on target, running now would win, 6 actions left.", "cell.lower"))
    }

    // MARK: Wins

    @Test func wonRunsInEveryModeNameTheActionsAndStarsWhereAwarded() throws {
        let modes: [ErosionPainterMode] = [.campaign, .daily(level: 4), .practice]
        let texts: [String] = [
            "The water carves the target canyon. Level won spending 2 actions, 3 of 3 stars.",
            "The water carves the target canyon. Level won spending 2 actions, 3 of 3 stars.",
            "The water carves the target canyon. Level won spending 2 actions.",
        ]
        for index in modes.indices {
            var core: Core = try Self.core(try Self.hand(), mode: modes[index], certified: 2)
            _ = try Self.step(&core, "cell.spillway", Self.values(Self.dam))
            _ = try Self.step(&core, "cell.lower", Self.values(Self.dam))
            let plan: Plan = try Self.step(&core, "erosion.run")
            #expect(plan == Plan(text: texts[index], kind: .outcome, haptic: .success, trigger: "erosion.run"),
                    "mode \(index)")
        }
        // Four actions against a certified two: 2 stars.
        var detour: Core = try Self.core(try Self.hand(), certified: 2)
        _ = try Self.step(&detour, "cell.rain", [1, 0])
        _ = try Self.step(&detour, "cell.clear", [1, 0])
        _ = try Self.step(&detour, "cell.spillway", Self.values(Self.dam))
        _ = try Self.step(&detour, "cell.lower", Self.values(Self.dam))
        #expect(try Self.step(&detour, "erosion.run")
                == Plan(text: "The water carves the target canyon. Level won spending 4 actions, 2 of 3 stars.",
                        kind: .outcome, haptic: .success, trigger: "erosion.run"))
    }

    @Test func aCatalogLevelWonByItsPlanNamesThreeStars() throws {
        var core: Core = try Core.opening(number: 1)
        let plan: [Action] = Core.arrangementPlan(of: try Core.generated(number: 1))
        try #require(plan.count == 1)
        for action in plan {
            let (control, values): (String, [Double]) = Self.input(action)
            let accepted: Plan = try Self.step(&core, control, values)
            #expect(accepted.kind == .state && accepted.haptic == .selection && accepted.trigger == control)
            #expect(accepted.text?.hasSuffix(" of \(core.play.level.canyon.count) canyon cells on target, running "
                                                 + "now would win, \(core.play.actionsLeft) actions left.") == true)
        }
        #expect(try Self.step(&core, "erosion.run")
                == Plan(text: "The water carves the target canyon. Level won spending 1 action, 3 of 3 stars.",
                        kind: .outcome, haptic: .success, trigger: "erosion.run"))
        // The next level opens with its tutorial (levels 1 … 3 carry it).
        #expect(try Self.step(&core, "level.next") == Self.level("Level 2, band 1, campaign. " + Self.shapeText))
    }

    // MARK: Failures

    @Test func failedRunsOfEveryKindAnnounceTheExplanation() throws {
        let levels: [Level] = [
            try Self.hand(),
            try Self.hand(guardHeight: 7),
            try Self.hand(drain: .south),
            try Self.hand(target: 4),
        ]
        let cuts: [Bool] = [false, true, true, true]
        let sentences: [String] = [
            "Flood basin (1, 1) floods with flow 2 on epoch 1.",
            "Ridge (0, 1) worn to 6, below its guard 7, on epoch 3.",
            "Canyon (2, 1) drains east instead of draining south; 1 canyon cell off the target drainage, tolerance 0.",
            "Canyon (2, 1) depth 2 of target 4, tolerance 1.",
        ]
        let onTarget: [Int] = [0, 1, 0, 0]
        let left: [Int] = [8, 6, 6, 6]
        let codes: [String] = ["flood", "ridge", "drainage", "depth"]
        for index in levels.indices {
            var core: Core = try Self.core(levels[index])
            if cuts[index] {
                _ = try Self.step(&core, "cell.spillway", Self.values(Self.dam))
                _ = try Self.step(&core, "cell.lower", Self.values(Self.dam))
            }
            let failed: Plan = try Self.step(&core, "erosion.run")
            #expect(core.play.failure?.code == codes[index])
            let outcome: Plan = Plan(text: sentences[index] + " " + Self.advice, kind: .outcome, haptic: .warning,
                                     trigger: "erosion.run")
            #expect(failed == outcome, "failure \(codes[index])")
            // An undo out of the failed run returns to playing: a state with the progress.
            let undo: Plan = try Self.step(&core, "play.undo")
            #expect(undo == Self.state("Undone. \(onTarget[index]) of 1 canyon cells on target, running now would "
                                           + "fail, \(left[index]) actions left.", "play.undo"),
                    "undo \(codes[index])")
            // A redo restores the failed moment: the outcome again, from the redo.
            let redo: Plan = try Self.step(&core, "play.redo")
            #expect(redo == Plan(text: outcome.text, kind: .outcome, haptic: .warning, trigger: "play.redo"))
        }
    }

    // MARK: Refusals

    @Test func refusalsOfEveryCodeAreOneSentenceBareAndPrefixed() throws {
        let codes: [String] = ["r02-g23.locked", "r02-g23.date", "r02-g23.action", "r02-g23.budget", "r02-g23.stage",
                               "r02-g23.stale", "r02-g23.level", "r02-g23.generation", "r02-g23.not-whole",
                               "r02-g23.epoch", "r02-g23.no-replay", "r02-g23.replay-end", "r02-g23.replay",
                               "r02-g23.malformed", "action.out-of-range", ""]
        let texts: [String] = [
            "That level is not open yet.",
            "That date cannot be used.",
            "That cell cannot be changed that way (off the board, not editable, above the ceiling, below the floor, "
                + "no reserve left, an outlet, off the rain sites, already rained on, the cloud limit reached or no "
                + "cloud to clear), or there is nothing to undo or redo.",
            "No actions are left: run the erosion or undo a change.",
            "The play is over: undo a failed run or go to the next level.",
            "The play changed before the action arrived.",
            "The next level could not be made.",
            "The next level could not be made.",
            "The column, row and epoch must be whole numbers.",
            "Only the epochs the erosion has run can be shown.",
            "There is no saved solution to replay for this level.",
            "The replay is over.",
            "Stop the replay first.",
            "That action is not available now.",
            "That action is not available now.",
            "That action is not available now.",
        ]
        #expect(ErosionPainterExperienceRule.locked == codes[0])
        #expect(ErosionPainterExperienceRule.date == codes[1])
        #expect(ErosionPainterError.action("x").reasonCode == codes[2])
        #expect(ErosionPainterError.budget.reasonCode == codes[3])
        #expect(ErosionPainterError.stage.reasonCode == codes[4])
        #expect(ErosionPainterError.stale.reasonCode == codes[5])
        #expect(ErosionPainterError.level("x").reasonCode == codes[6])
        #expect(ErosionPainterError.generation(3).reasonCode == codes[7])
        #expect(ErosionPainterExperienceRule.notWhole == codes[8])
        #expect(ErosionPainterExperienceRule.epoch == codes[9])
        #expect(ErosionPainterExperienceRule.noReplay == codes[10])
        #expect(ErosionPainterExperienceRule.replayEnd == codes[11])
        #expect(ErosionPainterExperienceRule.replay == codes[12])
        #expect(ErosionPainterError.malformed("x").reasonCode == codes[13])
        #expect(Plan.rulePrefix == "action.rule.")
        #expect(Plan.defaultRefusalText == "That action is not available now.")
        for index in codes.indices {
            let code: String = codes[index]
            let expected: Plan = Plan(text: texts[index], kind: .rejection, haptic: .error, trigger: code)
            #expect(Plan.refused(code: code) == expected, "code \(code)")
            #expect(Plan.refused(code: Plan.rulePrefix + code) == expected, "prefixed \(code)")
            #expect(Plan.refusalText(code: code) == texts[index])
            #expect(Plan.refusalText(code: Plan.rulePrefix + code) == texts[index])
            #expect(Plan.bareCode(Plan.rulePrefix + code) == code)
        }
    }

    @Test func refusalsTheCoreReturnsReadTheirCodes() throws {
        var core: Core = try Self.core(try Self.hand(budget: 1))
        let controls: [String] = ["play.undo", "cell.raise", "erosion.show", "level.select", "mode.daily"]
        let values: [[Double]] = [[], [1.5, 2], [30], [9], [2026, 2, 30]]
        let codes: [String] = ["r02-g23.action", "r02-g23.not-whole", "r02-g23.epoch", "r02-g23.locked",
                               "r02-g23.date"]
        for index in controls.indices {
            let result: ActionResult = Self.apply(&core, controls[index], values[index])
            #expect(result.code == Plan.rulePrefix + codes[index], "\(controls[index])")
            let plan: Plan = Plan.refused(code: result.code)
            #expect(plan.trigger == codes[index] && plan.kind == .rejection && plan.haptic == .error)
            #expect(plan.text == Plan.refusalText(code: codes[index]))
        }
        _ = try Self.step(&core, "cell.lower", Self.values(Self.dam))
        let budget: ActionResult = Self.apply(&core, "cell.lower", Self.values(Self.dam))
        #expect(Plan.refused(code: budget.code)
                == Plan(text: "No actions are left: run the erosion or undo a change.", kind: .rejection,
                        haptic: .error, trigger: "r02-g23.budget"))
        _ = try Self.step(&core, "erosion.run")
        try #require(core.play.stage == .failed)
        let stage: ActionResult = Self.apply(&core, "play.redo")
        #expect(Plan.refused(code: stage.code).text == "The play is over: undo a failed run or go to the next level.")
        #expect(Plan.refused(code: stage.code).trigger == "r02-g23.stage")
    }

    // MARK: Level and mode changes

    @Test func levelAndModeChangesAnnounceTheLevelBandModeAndTutorial() throws {
        var core: Core = try Core.opening(number: 1)
        #expect(try Self.step(&core, "mode.practice") == Self.level("Level 1, band 1, practice. " + Self.shapeText))
        #expect(try Self.step(&core, "mode.campaign") == Self.level("Level 1, band 1, campaign. " + Self.shapeText))
        #expect(ErosionPainterProgress.dailyLevel(year: 2026, month: 11, day: 28) == 18)
        #expect(try Self.step(&core, "mode.daily", [2026, 11, 28]) == Self.level("Level 18, band 1, daily."))
        #expect(try Self.step(&core, "level.select", [1])
                == Self.level("Level 1, band 1, campaign. " + Self.shapeText))
        // Dismissing the tutorial plans nothing; reopening the untouched play shows it again (case 3).
        #expect(try Self.step(&core, "tutorial.dismiss") == Plan.none)
        #expect(core.tutorial == .done)
        #expect(try Self.step(&core, "mode.campaign") == Self.level("Level 1, band 1, campaign. " + Self.shapeText))
        #expect(Plan.modeName(.campaign) == "campaign")
        #expect(Plan.modeName(.practice) == "practice")
        #expect(Plan.modeName(.daily(level: 18)) == "daily")
        #expect(Plan.modeName(.replay(level: 18)) == "replay")
    }

    // MARK: Replay and reconciliation (feature 527)

    @Test func aReplayIsAnnouncedLikeItsActionsAndItsWinClaimsNoStars() throws {
        var core: Core = try Core.opening(number: 1)
        let plan: [Action] = Core.arrangementPlan(of: try Core.generated(number: 1))
        try #require(plan == [.spillway(Cell(column: 2, row: 1))])
        var campaignStep: Core = core
        let (control, values): (String, [Double]) = Self.input(plan[0])
        let expectedStep: Plan = try Self.step(&campaignStep, control, values)
        _ = try Self.step(&core, control, values)
        _ = try Self.step(&core, "erosion.run")
        // Replay start: a fresh opening in mode replay, the tutorial done.
        #expect(try Self.step(&core, "replay.start", [1]) == Self.level("Level 1, band 1, replay."))
        // A step: announced and felt like the spillway it applies, its trigger that action's control.
        let step: Plan = try Self.step(&core, "replay.step")
        #expect(step == expectedStep && step.trigger == "cell.spillway" && step.haptic == .selection)
        // Scrubbing the epochs during the replay plans nothing.
        #expect(try Self.step(&core, "erosion.show", [0]) == Plan.none)
        // The final step is the run: the win without stars.
        #expect(try Self.step(&core, "replay.step")
                == Plan(text: "The water carves the target canyon. Level won spending 1 action.",
                        kind: .outcome, haptic: .success, trigger: "erosion.run"))
        // Refusals in replay read their sentences.
        let ended: ActionResult = Self.apply(&core, "replay.step")
        #expect(Plan.refused(code: ended.code).text == "The replay is over.")
        let blocked: ActionResult = Self.apply(&core, "level.next")
        #expect(Plan.refused(code: blocked.code) == Plan(text: "Stop the replay first.", kind: .rejection,
                                                         haptic: .error, trigger: "r02-g23.replay"))
        // Replay stop: campaign at the level, with its tutorial.
        #expect(try Self.step(&core, "replay.stop") == Self.level("Level 1, band 1, campaign. " + Self.shapeText))
        let missing: ActionResult = Self.apply(&core, "replay.step")
        #expect(Plan.refused(code: missing.code).text == "There is no saved solution to replay for this level.")
        // The sound setting plans nothing.
        let quiet: Core = core
        _ = Self.apply(&core, "settings.sound", [1])
        #expect(core.soundOn && Plan.after(old: quiet, new: core) == Plan.none)
    }

    @Test func droppedResultsAreSaidOnce() {
        #expect(Plan.droppedText(1) == "1 saved result could not be checked and was removed.")
        #expect(Plan.droppedText(3) == "3 saved results could not be checked and were removed.")
        #expect(Plan.droppedText(0).isEmpty && Plan.droppedText(-1).isEmpty)
        #expect(Plan.dropped(count: 2) == Plan(text: "2 saved results could not be checked and were removed.",
                                               kind: .state, haptic: nil, trigger: Plan.droppedTrigger))
        #expect(Plan.dropped(count: 0) == Plan.none)
    }

    // MARK: Nothing to say

    @Test func showingAnEpochPresentationAndAnUnchangedCorePlanNothing() throws {
        var core: Core = try Self.core(try Self.hand())
        #expect(Plan.after(old: core, new: core) == Plan.none)
        _ = try Self.step(&core, "cell.spillway", Self.values(Self.dam))
        _ = try Self.step(&core, "cell.lower", Self.values(Self.dam))
        try #require(core.play.report.epochs.count == 3)
        for epoch in 0...core.play.report.epochs.count {
            #expect(try Self.step(&core, "erosion.show", [Double(epoch)]) == Plan.none, "epoch \(epoch)")
        }
        var view: Core = core
        view.setTool(.lower)
        view.inspect(Cell(column: 1, row: 1))
        view.setPreview([.raise(Cell(column: 1, row: 3))])
        #expect(Plan.after(old: core, new: view) == Plan.none)
        #expect(Plan.none == Plan(text: nil, kind: nil, haptic: nil, trigger: ""))
    }

    @Test func aRevealedHintIsAStateWithoutHaptic() throws {
        #expect(Plan.hint(text: "Raise the ground at (2, 1)")
                == Plan(text: "Raise the ground at (2, 1)", kind: .state, haptic: nil, trigger: "hint"))
        let core: Core = try Core.opening(number: 1)
        let hint: ErosionPainterHint = try #require(core.hint(level: 1))
        let plan: Plan = Plan.hint(text: hint.text)
        #expect(plan.text == hint.text && plan.kind == .state && plan.haptic == nil && plan.trigger == "hint")
    }

    // MARK: Determinism

    /// The plans of a seeded script of 60 adapter actions (arrangement actions, runs, undos, redos, shown epochs) on
    /// the hand level, a refused action planned by its code.
    static func scriptedPlans(seed: UInt64) throws -> [Plan] {
        var random: SeededRandom = SeededRandom(seed: seed)
        var core: Core = try Self.core(try Self.hand(budget: 12))
        var plans: [Plan] = []
        for _ in 0..<60 {
            let pick: Int = random.int(0...9)
            let column: Double = Double(random.int(0...4))
            let row: Double = Double(random.int(0...3))
            var control: String = "cell.raise"
            var values: [Double] = [column, row]
            switch pick {
            case 0: control = "cell.raise"
            case 1: control = "cell.lower"
            case 2: control = "cell.spillway"
            case 3: control = "cell.rain"
            case 4: control = "cell.clear"
            case 5: control = "play.undo"; values = []
            case 6: control = "play.redo"; values = []
            case 7: control = "erosion.show"; values = [Double(random.int(0...4))]
            case 8: control = "erosion.run"; values = []
            default: control = "cell.lower"; values = Self.values(Self.dam)
            }
            let old: Core = core
            let result: ActionResult = Self.apply(&core, control, values)
            if result == .accepted {
                let plan: Plan = Plan.after(old: old, new: core)
                #expect(plan == Plan.after(old: old, new: core))
                plans.append(plan)
            } else {
                plans.append(Plan.refused(code: result.code))
            }
            if core.play.stage == .won {
                core.reset()
            }
        }
        return plans
    }

    @Test func equalInputsGiveEqualPlans() throws {
        let first: [Plan] = try Self.scriptedPlans(seed: Self.seed)
        let second: [Plan] = try Self.scriptedPlans(seed: Self.seed)
        #expect(first.count == 60)
        #expect(first == second)
        var kinds: Set<String> = []
        for plan in first {
            if let kind = plan.kind { kinds.insert(kind.rawValue) }
            // A haptic always comes with its kind: selection for a state, success or warning for an outcome, error
            // for a rejection; a level change and a hint have none.
            switch plan.kind {
            case .state?: #expect(plan.haptic == .selection)
            case .outcome?: #expect(plan.haptic == .success || plan.haptic == .warning)
            case .rejection?: #expect(plan.haptic == .error)
            case .level?: #expect(plan.haptic == nil)
            case nil: #expect(plan == Plan.none)
            }
        }
        #expect(kinds.contains("state") && kinds.contains("rejection"))
    }

    // MARK: Summary

    @Test func theSummaryElementReadsActionsProgressCursorEpochAndLevel() throws {
        var core: Core = try Self.core(try Self.hand())
        #expect(Plan.summaryText(core: core, cursor: Self.dam)
                == "8 actions left. Canyon 0 of 1 cells on target; ridges held; basin floods, flow 2; running now "
                + "would fail: flood basin (1, 1) floods with flow 2 on epoch 1. Cursor: (2, 1): height 10, drains "
                + "east, flow 0, canyon target 2. Shown: epoch 1 of 1. Level 4, band 1.")
        _ = try Self.step(&core, "cell.spillway", Self.values(Self.dam))
        _ = try Self.step(&core, "cell.lower", Self.values(Self.dam))
        _ = try Self.step(&core, "erosion.show", [2])
        #expect(Plan.summaryText(core: core, cursor: Self.dam)
                == "6 actions left. Canyon 1 of 1 cells on target; ridges held; basin dry; running now would win. "
                + "Cursor: (2, 1): height 7, drains east, flow 2, canyon target 2. Shown: epoch 2 of 3. Level 4, "
                + "band 1.")
        let off: String = Plan.summaryText(core: core, cursor: Cell(column: 20, row: 2))
        #expect(off.contains("Cursor: (20, 2): off the board."))
        #expect(Plan.canyonOnTarget(core.play) == 1)
        var ridge: Core = try Self.core(try Self.hand(guardHeight: 7, budget: 3), number: 45)
        _ = try Self.step(&ridge, "cell.spillway", Self.values(Self.dam))
        _ = try Self.step(&ridge, "cell.lower", Self.values(Self.dam))
        let words: String = Plan.summaryText(core: ridge, cursor: Cell(column: 0, row: 0))
        #expect(words.hasPrefix("1 action left. Canyon 1 of 1 cells on target; ridge (0, 1) worn to 6, below its "
                                    + "guard 7, on epoch 3; basin dry; running now would fail. Cursor: (0, 0): "))
        #expect(words.hasSuffix("Level 45, band 3."))
        #expect(Plan.canyonOnTarget(try Core.freshPlay(of: try Self.hand())) == 0)
    }
}
