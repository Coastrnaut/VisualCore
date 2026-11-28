// MyceliumArchitectFeedbackPlanTests — feature 516 (R02-G22-06) T-R02G2206-003 (FR-R02G2206-001, 002, 003, 005;
// SC-R02G2206-002; clarifications Q1, Q2, Q4). The announcements, haptics and triggers of Mycelium Architect compared
// exactly: scripted nutrient, blocker, clear, seed and unseed actions, undos and redos on a hand level (each followed
// by the terminals reached, the verdict and the actions left); refusals of every code (locked, date, action, budget,
// stage, stale, level, generation, not-whole, pulse and the default), bare and with the engine's `action.rule.`
// prefix, and refusals the core itself returns; won runs in campaign, daily and practice (stars only where awarded);
// failed runs of every failure kind (toxic, starved, unreached, overweight) with feature 515's explanation, an undo out
// of a failed run and its redo; level and mode changes with the tutorial instruction; a revealed hint; showing a pulse,
// dismissing the tutorial and an unchanged core plan nothing; equal inputs give equal plans over a seeded script (seed
// 2 516); the summary element of clarification Q4. Mode, tutorial step and certified count are feature 515's adapter
// state on the cores (hand cores built through the adapter's internal initialiser). Level facts used: the hand level
// of feature 511's play tests (9 × 5, root (1, 2), terminal (7, 2); seeded east the tip reaches the terminal, seeded
// west it does not); level 1's certified plan is one action and it carries the tutorial; the daily level of
// 2026-11-27 is 31. Explicit types, plain loops, no nested closure literals; each test well under 10 s; no clock.
// Feature 517 (R02-G22-07) T-R02G2207-003 (clarifications Q2, Q4): the replay refusal codes have their sentences and the
// mode name "replay"; a replay step is announced like the action it applies, replay start and stop like a fresh
// opening, a replayed win claims no stars; the dropped-results sentence for one and for several results.
import Foundation
@testable import MyceliumArchitectCore
import Testing
import VisualCoreExperience
import VisualCoreSimulation

@Suite struct MyceliumArchitectFeedbackPlanTests {
    typealias Plan = MyceliumArchitectFeedbackPlan
    typealias Core = MyceliumArchitectExperienceCore
    typealias Level = MyceliumArchitectLevel
    typealias Cell = MyceliumArchitectCell
    typealias Action = MyceliumArchitectAction

    /// The test seed of the feature.
    static let seed: UInt64 = 2_516

    /// The advice that ends every failure explanation.
    static let advice: String = "Undo the last action or retry the level."

    /// The first tutorial step's instruction with its full stop, as a level announcement says it.
    static let placeText: String = "Change the growth: tap an empty site to place a nutrient (choose Blocker to turn "
        + "growth away), or drag from the root to seed a filament; the ghost veins show where the growth will go."

    /// The hand level of feature 511's play tests: a 9 × 5 board, root (1, 2), terminal (7, 2), strength 1, reach 4,
    /// curvature 1, obstacle 0, 16 pulses, no sites (every empty cell may take a placement). Seeded east the tip grows
    /// (2, 2) … (8, 2) and reaches the terminal; seeded west it grows (0, 2) only.
    static func hand(toxins: [Cell] = [], nutrientBudget: Int = 4094, weightLimit: Int = 4094,
                     budget: Int = 8) throws(MyceliumArchitectError) -> Level {
        try Level(id: "hand", seed: 7, difficulty: 1, width: 9, height: 5, root: Cell(column: 1, row: 2),
                  terminals: [Cell(column: 7, row: 2)], rocks: [], toxins: toxins, fixedNutrients: [],
                  strength: 1, reach: 4, curvature: 1, obstacle: 0, maxNutrients: 1, maxBlockers: 1, maxSeeds: 2,
                  startSeeds: [], pulses: 16, nutrientBudget: nutrientBudget, weightLimit: weightLimit,
                  budget: budget, tutorial: false)
    }

    /// A core playing a fresh play of `level` as level number `number` in `mode` with tutorial step `tutorial` and a
    /// certified plan of `certified` actions (feature 515's adapter state); levels 1 … `number` open.
    static func core(_ level: Level, number: Int = 4, mode: MyceliumArchitectMode = .campaign,
                     tutorial: MyceliumArchitectTutorialStep = .done, certified: Int = 1) throws -> Core {
        let play: MyceliumArchitectPlay = try Core.freshPlay(of: level)
        let plan: [Action] = Array(repeating: Action.seed(.east), count: max(certified, 0))
        var progress: MyceliumArchitectProgress = MyceliumArchitectProgress()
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

    /// The adapter control and values of kernel action `action`.
    static func input(_ action: Action) -> (String, [Double]) {
        switch action {
        case .nutrient(let cell): ("cell.nutrient", [Double(cell.column), Double(cell.row)])
        case .blocker(let cell): ("cell.blocker", [Double(cell.column), Double(cell.row)])
        case .clear(let cell): ("cell.clear", [Double(cell.column), Double(cell.row)])
        case .seed(let direction): ("root.seed", [Double(direction.rawValue)])
        case .unseed(let direction): ("root.unseed", [Double(direction.rawValue)])
        case .run: ("growth.run", [])
        }
    }

    /// A `state` plan of `text` with haptic `selection` and trigger `trigger`.
    static func state(_ text: String, _ trigger: String) -> Plan {
        Plan(text: text, kind: .state, haptic: .selection, trigger: trigger)
    }

    // MARK: Accepted actions

    @Test func arrangementActionsAnnounceTheChangeThenTheProgress() throws {
        var core: Core = try Self.core(try Self.hand())
        let controls: [String] = ["cell.nutrient", "cell.blocker", "cell.clear", "cell.clear", "root.seed",
                                  "root.seed", "root.unseed"]
        let values: [[Double]] = [[4, 4], [4, 0], [4, 4], [4, 0], [2], [6], [6]]
        let expected: [Plan] = [
            Self.state("Nutrient placed at (4, 4). 0 of 1 terminals reached, running now would fail, 7 actions left.",
                       "cell.nutrient"),
            Self.state("Blocker placed at (4, 0). 0 of 1 terminals reached, running now would fail, 6 actions left.",
                       "cell.blocker"),
            Self.state("Cleared (4, 4). 0 of 1 terminals reached, running now would fail, 5 actions left.",
                       "cell.clear"),
            Self.state("Cleared (4, 0). 0 of 1 terminals reached, running now would fail, 4 actions left.",
                       "cell.clear"),
            Self.state("Filament seeded to the east. 1 of 1 terminals reached, running now would win, 3 actions left.",
                       "root.seed"),
            Self.state("Filament seeded to the west. 1 of 1 terminals reached, running now would win, 2 actions left.",
                       "root.seed"),
            Self.state("Filament to the west removed. 1 of 1 terminals reached, running now would win, 1 action left.",
                       "root.unseed"),
        ]
        for index in controls.indices {
            let plan: Plan = try Self.step(&core, controls[index], values[index])
            #expect(plan == expected[index], "step \(index)")
        }
        let undo: Plan = try Self.step(&core, "play.undo")
        #expect(undo == Self.state("Undone. 1 of 1 terminals reached, running now would win, 2 actions left.",
                                   "play.undo"))
        let redo: Plan = try Self.step(&core, "play.redo")
        #expect(redo == Self.state("Redone. 1 of 1 terminals reached, running now would win, 1 action left.",
                                   "play.redo"))
        let won: Plan = try Self.step(&core, "growth.run")
        #expect(won == Plan(text: "Every terminal reached within the limits. Level won spending 7 actions, 1 of 3 "
                                + "stars.",
                            kind: .outcome, haptic: .success, trigger: "growth.run"))
    }

    @Test func severalPlayerRecordsSayTheProgressAloneWithTheLastControl() throws {
        let old: Core = try Self.core(try Self.hand())
        var new: Core = old
        Self.apply(&new, "root.seed", [6])
        Self.apply(&new, "root.seed", [2])
        #expect(Plan.after(old: old, new: new)
                == Self.state("1 of 1 terminals reached, running now would win, 6 actions left.", "root.seed"))
    }

    // MARK: Wins

    @Test func wonRunsInEveryModeNameTheActionsAndStarsWhereAwarded() throws {
        let modes: [MyceliumArchitectMode] = [.campaign, .daily(level: 4), .practice]
        let texts: [String] = [
            "Every terminal reached within the limits. Level won spending 1 action, 3 of 3 stars.",
            "Every terminal reached within the limits. Level won spending 1 action, 3 of 3 stars.",
            "Every terminal reached within the limits. Level won spending 1 action.",
        ]
        for index in modes.indices {
            var core: Core = try Self.core(try Self.hand(), mode: modes[index])
            _ = try Self.step(&core, "root.seed", [2])
            let plan: Plan = try Self.step(&core, "growth.run")
            #expect(plan == Plan(text: texts[index], kind: .outcome, haptic: .success, trigger: "growth.run"),
                    "mode \(index)")
        }
        // Three actions against a certified one: 2 stars.
        var detour: Core = try Self.core(try Self.hand())
        _ = try Self.step(&detour, "root.seed", [6])
        _ = try Self.step(&detour, "root.unseed", [6])
        _ = try Self.step(&detour, "root.seed", [2])
        #expect(try Self.step(&detour, "growth.run")
                == Plan(text: "Every terminal reached within the limits. Level won spending 3 actions, 2 of 3 stars.",
                        kind: .outcome, haptic: .success, trigger: "growth.run"))
    }

    @Test func aCatalogLevelWonByItsPlanNamesThreeStars() throws {
        var core: Core = try Core.opening(number: 1)
        let plan: [Action] = Core.arrangementPlan(of: try Core.generated(number: 1))
        try #require(plan.count == 1)
        for action in plan {
            let (control, values): (String, [Double]) = Self.input(action)
            let accepted: Plan = try Self.step(&core, control, values)
            #expect(accepted.kind == .state && accepted.haptic == .selection && accepted.trigger == control)
        }
        #expect(try Self.step(&core, "growth.run")
                == Plan(text: "Every terminal reached within the limits. Level won spending 1 action, 3 of 3 stars.",
                        kind: .outcome, haptic: .success, trigger: "growth.run"))
        // The next level opens with its tutorial (levels 1 … 3 carry it).
        #expect(try Self.step(&core, "level.next")
                == Plan(text: "Level 2, band 1, campaign. " + Self.placeText, kind: .level, haptic: nil,
                        trigger: "level"))
    }

    // MARK: Failures

    @Test func failedRunsOfEveryKindAnnounceTheExplanation() throws {
        let levels: [Level] = [
            try Self.hand(toxins: [Cell(column: 4, row: 2)]),
            try Self.hand(nutrientBudget: 6, weightLimit: 6),
            try Self.hand(),
            try Self.hand(weightLimit: 13),
        ]
        let seeds: [Double] = [2, 2, 6, 2]
        let sentences: [String] = [
            "Tip 1 grew into toxin at (4, 2) on pulse 3.",
            "Tip 1 ran out of nutrient on pulse 4: growing to (5, 2) would make the branch weight 8, above the budget "
                + "of 6.",
            "Terminal 1 at (7, 2) was not reached.",
            "The network's branch weight 14 is above the limit of 13.",
        ]
        let reached: [Int] = [0, 0, 0, 1]
        let codes: [String] = ["toxic", "starved", "unreached", "overweight"]
        for index in levels.indices {
            var core: Core = try Self.core(levels[index])
            _ = try Self.step(&core, "root.seed", [seeds[index]])
            let failed: Plan = try Self.step(&core, "growth.run")
            #expect(core.play.failure?.code == codes[index])
            let outcome: Plan = Plan(text: sentences[index] + " " + Self.advice, kind: .outcome, haptic: .warning,
                                     trigger: "growth.run")
            #expect(failed == outcome, "failure \(codes[index])")
            // An undo out of the failed run returns to playing: a state with the progress.
            let undo: Plan = try Self.step(&core, "play.undo")
            #expect(undo == Self.state("Undone. \(reached[index]) of 1 terminals reached, running now would fail, 7 "
                                           + "actions left.", "play.undo"), "undo \(codes[index])")
            // A redo restores the failed moment: the outcome again, from the redo.
            let redo: Plan = try Self.step(&core, "play.redo")
            #expect(redo == Plan(text: outcome.text, kind: .outcome, haptic: .warning, trigger: "play.redo"))
        }
        // A run from the start (nothing seeded) fails unreached.
        var empty: Core = try Self.core(try Self.hand())
        #expect(try Self.step(&empty, "growth.run")
                == Plan(text: "Terminal 1 at (7, 2) was not reached. " + Self.advice, kind: .outcome,
                        haptic: .warning, trigger: "growth.run"))
    }

    // MARK: Refusals

    @Test func refusalsOfEveryCodeAreOneSentenceBareAndPrefixed() throws {
        let codes: [String] = ["r02-g22.locked", "r02-g22.date", "r02-g22.action", "r02-g22.budget", "r02-g22.stage",
                               "r02-g22.stale", "r02-g22.level", "r02-g22.generation", "r02-g22.not-whole",
                               "r02-g22.pulse", "r02-g22.no-replay", "r02-g22.replay-end", "r02-g22.replay",
                               "r02-g22.malformed", "action.out-of-range", ""]
        let texts: [String] = [
            "That level is not open yet.",
            "That date cannot be used.",
            "That cell or direction cannot be changed that way (off the board, not empty, not a site, a limit "
                + "reached, a starting seed or nothing to clear), or there is nothing to undo or redo.",
            "No actions are left: run the growth or undo a change.",
            "The play is over: undo a failed run or go to the next level.",
            "The play changed before the action arrived.",
            "The next level could not be made.",
            "The next level could not be made.",
            "The column, row, direction and pulse must be whole numbers.",
            "Only the pulses the growth has run can be shown.",
            "There is no saved solution to replay for this level.",
            "The replay is over.",
            "Stop the replay first.",
            "That action is not available now.",
            "That action is not available now.",
            "That action is not available now.",
        ]
        #expect(MyceliumArchitectExperienceRule.locked == codes[0])
        #expect(MyceliumArchitectExperienceRule.date == codes[1])
        #expect(MyceliumArchitectError.action("x").reasonCode == codes[2])
        #expect(MyceliumArchitectError.budget.reasonCode == codes[3])
        #expect(MyceliumArchitectError.stage.reasonCode == codes[4])
        #expect(MyceliumArchitectError.stale.reasonCode == codes[5])
        #expect(MyceliumArchitectError.level("x").reasonCode == codes[6])
        #expect(MyceliumArchitectError.generation(3).reasonCode == codes[7])
        #expect(MyceliumArchitectExperienceRule.notWhole == codes[8])
        #expect(MyceliumArchitectExperienceRule.pulse == codes[9])
        #expect(MyceliumArchitectExperienceRule.noReplay == codes[10])
        #expect(MyceliumArchitectExperienceRule.replayEnd == codes[11])
        #expect(MyceliumArchitectExperienceRule.replay == codes[12])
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
        let controls: [String] = ["play.undo", "cell.nutrient", "growth.show", "level.select", "mode.daily"]
        let values: [[Double]] = [[], [1.5, 2], [99], [9], [2026, 2, 30]]
        let codes: [String] = ["r02-g22.action", "r02-g22.not-whole", "r02-g22.pulse", "r02-g22.locked",
                               "r02-g22.date"]
        for index in controls.indices {
            let result: ActionResult = Self.apply(&core, controls[index], values[index])
            #expect(result.code == Plan.rulePrefix + codes[index], "\(controls[index])")
            let plan: Plan = Plan.refused(code: result.code)
            #expect(plan.trigger == codes[index] && plan.kind == .rejection && plan.haptic == .error)
            #expect(plan.text == Plan.refusalText(code: codes[index]))
        }
        _ = try Self.step(&core, "root.seed", [2])
        let budget: ActionResult = Self.apply(&core, "root.seed", [6])
        #expect(Plan.refused(code: budget.code)
                == Plan(text: "No actions are left: run the growth or undo a change.", kind: .rejection,
                        haptic: .error, trigger: "r02-g22.budget"))
        _ = try Self.step(&core, "growth.run")
        let stage: ActionResult = Self.apply(&core, "play.undo")
        #expect(Plan.refused(code: stage.code).text == "The play is over: undo a failed run or go to the next level.")
    }

    // MARK: Level and mode changes

    @Test func levelAndModeChangesAnnounceTheLevelBandModeAndTutorial() throws {
        var core: Core = try Core.opening(number: 1)
        let level: Plan = Plan(text: "Level 1, band 1, practice. " + Self.placeText, kind: .level, haptic: nil,
                               trigger: "level")
        #expect(try Self.step(&core, "mode.practice") == level)
        #expect(try Self.step(&core, "mode.campaign")
                == Plan(text: "Level 1, band 1, campaign. " + Self.placeText, kind: .level, haptic: nil,
                        trigger: "level"))
        #expect(try Self.step(&core, "mode.daily", [2026, 11, 27])
                == Plan(text: "Level 31, band 2, daily.", kind: .level, haptic: nil, trigger: "level"))
        #expect(try Self.step(&core, "level.select", [1])
                == Plan(text: "Level 1, band 1, campaign. " + Self.placeText, kind: .level, haptic: nil,
                        trigger: "level"))
        // Dismissing the tutorial plans nothing; reopening the untouched play shows it again (case 3).
        #expect(try Self.step(&core, "tutorial.dismiss") == Plan.none)
        #expect(core.tutorial == .done)
        #expect(try Self.step(&core, "mode.campaign")
                == Plan(text: "Level 1, band 1, campaign. " + Self.placeText, kind: .level, haptic: nil,
                        trigger: "level"))
        #expect(Plan.modeName(.campaign) == "campaign")
        #expect(Plan.modeName(.practice) == "practice")
        #expect(Plan.modeName(.daily(level: 31)) == "daily")
        #expect(Plan.modeName(.replay(level: 31)) == "replay")
    }

    // MARK: Replay and reconciliation (feature 517)

    @Test func aReplayIsAnnouncedLikeItsActionsAndItsWinClaimsNoStars() throws {
        var core: Core = try Core.opening(number: 1)
        let plan: [Action] = Core.arrangementPlan(of: try Core.generated(number: 1))
        try #require(plan == [.seed(.east)])
        var campaignStep: Core = core
        let (control, values): (String, [Double]) = Self.input(plan[0])
        let expectedStep: Plan = try Self.step(&campaignStep, control, values)
        _ = try Self.step(&core, control, values)
        _ = try Self.step(&core, "growth.run")
        // Replay start: a fresh opening in mode replay, the tutorial done.
        #expect(try Self.step(&core, "replay.start", [1])
                == Plan(text: "Level 1, band 1, replay.", kind: .level, haptic: nil, trigger: "level"))
        // A step: announced and felt like the seed it applies, its trigger that action's control.
        let step: Plan = try Self.step(&core, "replay.step")
        #expect(step == expectedStep && step.trigger == "root.seed" && step.haptic == .selection)
        // The final step is the run: the win without stars.
        #expect(try Self.step(&core, "replay.step")
                == Plan(text: "Every terminal reached within the limits. Level won spending 1 action.",
                        kind: .outcome, haptic: .success, trigger: "growth.run"))
        // Refusals in replay read their sentences.
        let ended: ActionResult = Self.apply(&core, "replay.step")
        #expect(Plan.refused(code: ended.code).text == "The replay is over.")
        let blocked: ActionResult = Self.apply(&core, "level.next")
        #expect(Plan.refused(code: blocked.code) == Plan(text: "Stop the replay first.", kind: .rejection,
                                                         haptic: .error, trigger: "r02-g22.replay"))
        // Replay stop: campaign at the level, with its tutorial.
        #expect(try Self.step(&core, "replay.stop")
                == Plan(text: "Level 1, band 1, campaign. " + Self.placeText, kind: .level, haptic: nil,
                        trigger: "level"))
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

    @Test func showingAPulseAndAnUnchangedCorePlanNothing() throws {
        var core: Core = try Self.core(try Self.hand())
        #expect(Plan.after(old: core, new: core) == Plan.none)
        _ = try Self.step(&core, "root.seed", [2])
        try #require(core.play.report.pulsesRun >= 2)
        for pulse in 0...core.play.report.pulsesRun {
            #expect(try Self.step(&core, "growth.show", [Double(pulse)]) == Plan.none, "pulse \(pulse)")
        }
        var view: Core = core
        view.setTool(.blocker)
        view.inspect(Cell(column: 3, row: 3))
        view.setPreview(.nutrient(Cell(column: 4, row: 4)))
        #expect(Plan.after(old: core, new: view) == Plan.none)
        #expect(Plan.none == Plan(text: nil, kind: nil, haptic: nil, trigger: ""))
    }

    @Test func aRevealedHintIsAStateWithoutHaptic() throws {
        #expect(Plan.hint(text: "Seed a filament to the east")
                == Plan(text: "Seed a filament to the east", kind: .state, haptic: nil, trigger: "hint"))
        let core: Core = try Core.opening(number: 1)
        let hint: MyceliumArchitectHint = try #require(core.hint(level: 1))
        let plan: Plan = Plan.hint(text: hint.text)
        #expect(plan.text == hint.text && plan.kind == .state && plan.haptic == nil && plan.trigger == "hint")
    }

    // MARK: Determinism

    /// The plans of a seeded script of 60 adapter actions (arrangement actions, runs, undos, redos, shown pulses) on
    /// the hand level, a refused action planned by its code.
    static func scriptedPlans(seed: UInt64) throws -> [Plan] {
        var random: SeededRandom = SeededRandom(seed: seed)
        var core: Core = try Self.core(try Self.hand(budget: 12))
        var plans: [Plan] = []
        for _ in 0..<60 {
            let pick: Int = random.int(0...9)
            let column: Double = Double(random.int(0...8))
            let row: Double = Double(random.int(0...4))
            let direction: Double = Double(random.int(0...7))
            var control: String = "cell.nutrient"
            var values: [Double] = [column, row]
            switch pick {
            case 0: control = "cell.nutrient"
            case 1: control = "cell.blocker"
            case 2: control = "cell.clear"
            case 3: control = "root.seed"; values = [direction]
            case 4: control = "root.unseed"; values = [direction]
            case 5: control = "play.undo"; values = []
            case 6: control = "play.redo"; values = []
            case 7: control = "growth.show"; values = [Double(random.int(0...4))]
            case 8: control = "growth.run"; values = []
            default: control = "root.seed"; values = [2]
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

    @Test func theSummaryElementReadsActionsProgressCursorPulseAndLevel() throws {
        var core: Core = try Self.core(try Self.hand())
        #expect(Plan.summaryText(core: core, cursor: Cell(column: 4, row: 4))
                == "8 actions left. Branch weight 0 of 4 094, budget 4 094; 0 of 1 terminals reached; running now "
                + "would fail: terminal 1 at (7, 2) was not reached. Cursor: (4, 4): nutrient value 0, empty, not "
                + "reached. Shown: pulse 0 of 0. Level 4, band 1.")
        _ = try Self.step(&core, "root.seed", [2])
        let pulses: Int = core.play.report.pulsesRun
        _ = try Self.step(&core, "growth.show", [2])
        #expect(Plan.summaryText(core: core, cursor: Cell(column: 7, row: 2))
                == "7 actions left. Branch weight 14 of 4 094, budget 4 094; 1 of 1 terminals reached; running now "
                + "would win. Cursor: (7, 2): nutrient value 0, terminal 1, grown at pulse 6. Shown: pulse 2 of "
                + "\(pulses). Level 4, band 1.")
        let off: String = Plan.summaryText(core: core, cursor: Cell(column: 20, row: 2))
        #expect(off.contains("Cursor: (20, 2): off the board."))
        #expect(Plan.terminalsReached(core.play) == 1)
        var one: Core = try Self.core(try Self.hand(budget: 2), number: 45)
        _ = try Self.step(&one, "root.seed", [2])
        #expect(Plan.summaryText(core: one, cursor: Cell(column: 0, row: 0)).hasPrefix("1 action left. "))
        #expect(Plan.summaryText(core: one, cursor: Cell(column: 0, row: 0)).hasSuffix("Level 45, band 3."))
        #expect(Plan.terminalsReached(try Core.freshPlay(of: try Self.hand())) == 0)
    }
}
