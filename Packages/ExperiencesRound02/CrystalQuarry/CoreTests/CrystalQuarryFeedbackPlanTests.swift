// CrystalQuarryFeedbackPlanTests — feature 536 (R02-G24-06) T-R02G2406-003 (FR-R02G2406-001, 002, 003, 008;
// SC-R02G2406-001, 002; clarifications Q1, Q2; research R1, R2). The announcements, haptics and triggers of Crystal
// Quarry compared exactly: a scripted session on level 1 (plane selections and a rotation planning nothing, a split, a
// take-back, undos and redos, a lift, a put-back, the winning commit, a refused undo of the won play and the next
// level), each accepted record followed by the target gems exposed, the energy left, the verdict and the actions left;
// several records in one change (a stroke's select and split) planning the last; refusals of every code (stage,
// action, budget, stale, level, generation, locked, date, not-whole, plane and the default), bare, with the game's
// `r02-g24.` and with the engine's `action.rule.` prefix, and refusals the core itself returns; won plays in campaign,
// daily and practice (stars only where awarded, fewer stars after undone detours); one failed commit of each of the
// five causes (energy, cleaved, carried, collapse, buried) found in the catalog, with feature 535's explanation, the
// undo out of it and the redo that fails again; level and mode changes with the tutorial instruction and a reset; a
// revealed hint; the outcome hold at 0.49 s and 0.5 s; the summary element and the plane value of clarification Q2;
// the feedback entry; and 200 seeded steps (8 scripts × 25 from seed 2_546) compared with a plan restated here, equal
// inputs giving equal plans. Feature 537 (R02-G24-07) T-R02G2407-003 (clarifications Q2, Q4): the replay refusal
// codes (no-replay, replay-end, replay) have their sentences and the mode name "replay"; a replay step is planned like
// the action it applies (a replayed select alone plans nothing), replay start and stop like a fresh opening, a replayed
// win claims no stars, and the sound setting plans nothing.
//
// Level facts used (the stored witness docs/games/crystal-quarry/levels/001.witness.json, read 2026-11-29, and the
// kernel's rules): level 1 is 5 × 4 with seeds (2, 3), (3, 3), (2, 2), (0, 0) (chunk 0 bedrock), energy 2, budget 9,
// planes vertical 2, rising 3, falling 0, one target (4, 1); its start pieces are (0, 0), (2, 0), (4, 1) and (0, 3),
// all supported, no node exposed. The certified plan splits piece (2, 0) along vertical plane 2 (cost 2 of the 2
// energy; the target stays buried) and lifts piece (2, 0) (the target exposed; the plan wins); the commit of the
// opening fails `buried` on target (4, 1). Levels 1 … 3 carry the tutorial; the daily level of 2026-11-29 is 97 (band
// 5) and of 2026-01-01 level 1. Explicit types, plain loops, no nested closure literals; no clock, no wall-clock
// asserts.
import Foundation
@testable import CrystalQuarryCore
import Testing
import VisualCoreExperience
import VisualCoreSimulation

@Suite struct CrystalQuarryFeedbackPlanTests {
    /// The plan under test.
    typealias Plan = CrystalQuarryFeedbackPlan
    /// The adapter core.
    typealias Core = CrystalQuarryExperienceCore
    /// A lattice cell.
    typealias Cell = CrystalQuarryCell

    /// The test seed of the feature.
    static let seed: UInt64 = 2_546

    /// The advice that ends every failure explanation, written here.
    static let advice: String = "Undo the last action or retry the level."

    /// The first tutorial step's instruction with its full stop, as a level announcement says it.
    static let cleaveText: String = "Cleave the rock: choose a cleavage plane (Plane or Rotate), pick a piece and "
        + "press Split; the ghost fracture shows the cut and its energy cost."

    /// The win's opening sentence, written here.
    static let wonText: String = "The slate parts and every target gem is exposed."

    /// The piece of level 1 the certified plan splits and lifts, and the cell both actions name.
    static let piece: Cell = Cell(column: 2, row: 0)

    // MARK: Helpers

    /// An adapter action of `control` with `values`.
    static func act(_ control: String, _ values: [Double] = []) -> ExperienceAction {
        ExperienceAction(control: control, values: values, step: 0)
    }

    /// The column and row of `cell` as action values.
    static func values(_ cell: Cell) -> [Double] { [Double(cell.column), Double(cell.row)] }

    /// Applies `control` with `values` to `core` and returns the result.
    @discardableResult
    static func apply(_ core: inout Core, _ control: String, _ values: [Double] = []) -> ActionResult {
        core.apply(act(control, values))
    }

    /// Applies an accepted action and returns the plan from before to after.
    static func step(_ core: inout Core, _ control: String, _ values: [Double] = []) throws -> Plan {
        let old: Core = core
        let result: ActionResult = apply(&core, control, values)
        try #require(result == .accepted, "\(control) \(values) was refused: \(result.code)")
        return Plan.after(old: old, new: core)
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
    static func won(_ text: String, _ trigger: String = "quarry.commit") -> Plan {
        Plan(text: text, kind: .outcome, haptic: .success, trigger: trigger)
    }

    /// The progress tail on level 1, written here: " t of 1 target gems exposed, energy e of 2 left, committing now
    /// would win (or fail), a actions left."
    static func tail(exposed: Int, energy: Int, wins: Bool, left: Int) -> String {
        " \(exposed) of 1 target gems exposed, energy \(energy) of 2 left, committing now would "
            + (wins ? "win" : "fail") + ", \(left) actions left."
    }

    /// A core playing a fresh play of level 1's copy with budget `budget` as level number 4 (no tutorial, campaign,
    /// levels 1 … 4 open, an empty certified plan), built through the adapter's internal initialiser.
    static func handCore(budget: Int) throws -> Core {
        let one: CrystalQuarryLevel = try Core.level(number: 1)
        let copy: CrystalQuarryLevel = try CrystalQuarryLevel(
            id: one.id, seed: one.seed, difficulty: one.difficulty, width: one.width, height: one.height,
            seeds: one.seeds, bedrock: one.bedrock, nodes: one.nodes, seams: one.seams, planes: one.planes,
            energy: one.energy, budget: budget, tutorial: false)
        let play: CrystalQuarryPlay = try Core.freshPlay(of: copy)
        var progress: CrystalQuarryProgress = CrystalQuarryProgress()
        progress.open(through: 4)
        let opening: Core.Opening = Core.Opening(play: play, progress: progress, tutorial: .done, certifiedMoves: [])
        return Core(levelNumber: 4, play: play, progress: progress, mode: .campaign, tutorial: .done,
                    certifiedMoves: [], openingNumber: 4, opening: opening)
    }

    // MARK: Words restated here

    /// A whole number with a true minus sign for negatives, written here.
    static func number(_ value: Int) -> String {
        value < 0 ? "\u{2212}" + String(-value) : String(value)
    }

    /// A cell, "(column, row)", written here.
    static func cellWords(_ cell: Cell) -> String {
        "(" + String(cell.column) + ", " + String(cell.row) + ")"
    }

    /// A plane, "falling plane 3", written here.
    static func planeWords(_ plane: CrystalQuarryPlane) -> String {
        var direction: String = "horizontal"
        switch plane.direction {
        case .horizontal: direction = "horizontal"
        case .vertical: direction = "vertical"
        case .rising: direction = "rising"
        case .falling: direction = "falling"
        }
        return direction + " plane " + number(plane.offset)
    }

    /// The words of a gem kind, written here.
    static func gemWords(_ kind: CrystalQuarryNode.Kind) -> String {
        switch kind {
        case .plain: return "gem"
        case .critical: return "critical gem"
        case .target: return "target gem"
        }
    }

    /// The failure explanation of `failure` on `level`, written here independently of the level's words.
    static func explanation(_ failure: CrystalQuarryFailure, level: CrystalQuarryLevel) -> String {
        var sentence: String = ""
        switch failure {
        case let .energy(step, plane, piece, cost, energyLeft):
            sentence = "Split " + String(step + 1) + ": " + planeWords(plane) + " across piece " + cellWords(piece)
                + " costs " + number(cost) + ", above the " + number(energyLeft) + " energy left."
        case let .cleaved(step, seam):
            let joined: CrystalQuarrySeam = level.seams[seam]
            sentence = "Split " + String(step + 1) + " crosses " + (joined.critical ? "critical seam " : "seam ")
                + cellWords(level.nodes[joined.a].cell) + " to " + cellWords(level.nodes[joined.b].cell) + "."
        case let .carried(piece, node):
            sentence = "Lifting piece " + cellWords(piece) + " carries " + gemWords(level.nodes[node].kind) + " "
                + cellWords(level.nodes[node].cell) + " away."
        case let .collapse(piece):
            sentence = "Piece " + cellWords(piece) + " unsupported."
        case let .buried(node):
            sentence = "Target " + cellWords(level.nodes[node].cell) + " buried."
        }
        return sentence + " " + advice
    }

    /// The cause of `failure`: energy, cleaved, carried, collapse or buried.
    static func cause(_ failure: CrystalQuarryFailure) -> String {
        switch failure {
        case .energy: return "energy"
        case .cleaved: return "cleaved"
        case .carried: return "carried"
        case .collapse: return "collapse"
        case .buried: return "buried"
        }
    }

    /// The tutorial instruction of `step` with its full stop, written here; empty for `done`.
    static func tutorialWords(_ step: CrystalQuarryTutorialStep) -> String {
        switch step {
        case .cleave:
            return cleaveText
        case .lift:
            return "Lift loose pieces to expose the target gems: pick a piece and press Lift; keep critical gems whole "
                + "and every other piece supported — a hint shows what to do next."
        case .recover:
            return "Press Commit to break the rock along the plan. Too little energy, a cleaved critical seam, a "
                + "critical gem carried away, an unsupported piece or a buried target fails it: undo and try another "
                + "plan."
        case .done:
            return ""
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
    static func restatedTail(_ play: CrystalQuarryPlay) -> String {
        var targets: Int = 0
        var exposed: Int = 0
        for index in 0..<play.level.nodes.count where play.level.nodes[index].kind == .target {
            targets += 1
            for node in play.report.exposedNodes where node == index { exposed += 1 }
        }
        let left: Int = play.level.budget - play.actionsSpent
        let actions: String = left == 1 ? "1 action left" : String(left) + " actions left"
        return " " + String(exposed) + " of " + String(targets) + " target gems exposed, energy "
            + number(play.report.energyLeft) + " of " + String(play.level.energy) + " left, committing now would "
            + (play.report.failure == nil ? "win" : "fail") + ", " + actions + "."
    }

    /// The plan from `old` to `new`, restated here from clarification Q1 without the plan's helpers.
    static func restated(old: Core, new: Core) -> Plan {
        if old.levelNumber != new.levelNumber || old.mode != new.mode { return restatedLevel(new) }
        let before: [CrystalQuarryRecord] = old.play.records
        let after: [CrystalQuarryRecord] = new.play.records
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
            let initial: CrystalQuarryTutorialStep = new.levelNumber <= 3 ? .cleave : .done
            if old.play == new.play && old.tutorial != new.tutorial && new.tutorial == initial
                && new.tutorial != .done && untouched {
                return restatedLevel(new)
            }
            return Plan.none
        }
        var last: CrystalQuarryRecord? = nil
        for index in before.count..<after.count {
            switch after[index].kind {
            case .split, .unsplit, .lift, .unlift, .commit, .undo, .redo: last = after[index]
            default: break
            }
        }
        guard let record = last else { return Plan.none }
        var trigger: String = ""
        switch record.kind {
        case .split: trigger = "cell.split"
        case .unsplit: trigger = "plan.unsplit"
        case .lift: trigger = "cell.lift"
        case .unlift: trigger = "cell.unlift"
        case .commit: trigger = "quarry.commit"
        case .undo: trigger = "play.undo"
        default: trigger = "play.redo"
        }
        let play: CrystalQuarryPlay = new.play
        if play.stage != old.play.stage && play.stage == .won {
            var spent: Int = 0
            for entry in play.records where entry.kind == .split || entry.kind == .lift { spent += 1 }
            var text: String = wonText + " Level won spending " + (spent == 1 ? "1 action" : "\(spent) actions")
            if new.mode != .practice {
                let certified: Int = new.certifiedMoves.count
                let stars: Int = spent <= certified ? 3 : (spent <= certified + 2 ? 2 : 1)
                text += ", \(stars) of 3 stars"
            }
            return won(text + ".", trigger)
        }
        if play.stage != old.play.stage && play.stage == .failed {
            let text: String = play.failure.map { explanation($0, level: play.level) } ?? advice
            return Plan(text: text, kind: .outcome, haptic: .warning, trigger: trigger)
        }
        var head: String = ""
        switch record.kind {
        case .undo: head = "Undone."
        case .redo: head = "Redone."
        case .split:
            if let step = play.report.steps.last {
                head = "Split " + String(step.index + 1) + ": " + planeWords(step.split.plane) + " across piece "
                    + cellWords(step.split.piece) + ", cost " + number(step.cost) + " of " + number(step.energyBefore)
                    + " energy left."
            }
        case .unsplit:
            head = "Split " + String(play.plan.splits.count + 1) + " taken back."
        case .lift:
            if case .lift(let cell)? = record.action {
                head = "Lifted piece " + cellWords(play.report.pieces[cell.row][cell.column]) + "."
            }
        case .unlift:
            if case .unlift(let cell)? = record.action {
                head = "Put back piece " + cellWords(play.report.pieces[cell.row][cell.column]) + "."
            }
        default: break
        }
        return state(head + restatedTail(play), trigger)
    }

    /// The refusal plan of `code`, restated here (clarification Q1).
    static func restatedRefusal(_ code: String) -> Plan {
        var bare: String = code
        if bare.hasPrefix("action.rule.") { bare = String(bare.dropFirst(12)) }
        if bare.hasPrefix("r02-g24.") { bare = String(bare.dropFirst(8)) }
        var text: String = "That action is not available now."
        switch bare {
        case "stage": text = "The level is over: undo a failed commit or go to the next level."
        case "action":
            text = "That cannot be done here (off the lattice, bedrock, a lifted piece, a repeated split, an empty "
                + "side, a piece not lifted, the plane already selected, one direction only), or there is nothing to "
                + "take back, undo or redo."
        case "budget": text = "No actions are left: take back a split or a lift, or commit."
        case "stale": text = "The play changed before the action arrived."
        case "level", "generation": text = "The next level could not be made."
        case "locked": text = "That level is not open yet, or there is no next open level."
        case "date": text = "That date cannot be used."
        case "not-whole": text = "The values must be whole numbers."
        case "plane": text = "This level has no plane of that number."
        default: break
        }
        return Plan(text: text, kind: .rejection, haptic: .error, trigger: bare)
    }

    // MARK: A scripted session

    @Test func aScriptedSessionOnLevel1AnnouncesEveryChange() throws {
        var core: Core = try Core.opening(number: 1)
        try #require(core.play.level.planes.count == 3 && core.play.level.energy == 2 && core.play.actionsLeft == 9)
        #expect(Plan.planeValue(core.play) == "plane 1 of 3, vertical plane 2")
        // Plane selections and a rotation alone plan nothing.
        #expect(try Self.step(&core, "plane.select", [1]) == Plan.none)
        #expect(Plan.planeValue(core.play) == "plane 2 of 3, rising plane 3")
        #expect(try Self.step(&core, "plane.rotate") == Plan.none)
        #expect(Plan.planeValue(core.play) == "plane 3 of 3, falling plane 0")
        #expect(try Self.step(&core, "plane.select", [0]) == Plan.none)
        // The certified split, its take-back, and the undo that restores it.
        let split: String = "Split 1: vertical plane 2 across piece (2, 0), cost 2 of 2 energy left."
        #expect(try Self.step(&core, "cell.split", Self.values(Self.piece))
                == Self.state(split + Self.tail(exposed: 0, energy: 0, wins: false, left: 8), "cell.split"))
        #expect(try Self.step(&core, "plan.unsplit")
                == Self.state("Split 1 taken back." + Self.tail(exposed: 0, energy: 2, wins: false, left: 8),
                              "plan.unsplit"))
        #expect(try Self.step(&core, "play.undo")
                == Self.state("Undone." + Self.tail(exposed: 0, energy: 0, wins: false, left: 8), "play.undo"))
        // The lift exposes the target; a put-back (named by another cell of the piece), its undo and redo.
        let lifted: Plan = Self.state("Lifted piece (2, 0)." + Self.tail(exposed: 1, energy: 0, wins: true, left: 7),
                                      "cell.lift")
        #expect(try Self.step(&core, "cell.lift", Self.values(Self.piece)) == lifted)
        #expect(try Self.step(&core, "cell.unlift", [4, 0])
                == Self.state("Put back piece (2, 0)." + Self.tail(exposed: 0, energy: 0, wins: false, left: 7),
                              "cell.unlift"))
        #expect(try Self.step(&core, "play.undo")
                == Self.state("Undone." + Self.tail(exposed: 1, energy: 0, wins: true, left: 7), "play.undo"))
        #expect(try Self.step(&core, "play.redo")
                == Self.state("Redone." + Self.tail(exposed: 0, energy: 0, wins: false, left: 7), "play.redo"))
        #expect(try Self.step(&core, "play.undo")
                == Self.state("Undone." + Self.tail(exposed: 1, energy: 0, wins: true, left: 7), "play.undo"))
        // The commit plans only its outcome: two actions against the certified two.
        #expect(try Self.step(&core, "quarry.commit")
                == Self.won(Self.wonText + " Level won spending 2 actions, 3 of 3 stars."))
        // A won play is final: an undo is refused.
        #expect(try Self.refusal(&core, "play.undo")
                == Plan(text: "The level is over: undo a failed commit or go to the next level.", kind: .rejection,
                        haptic: .error, trigger: "stage"))
        // The next level opens with its tutorial.
        #expect(try Self.step(&core, "level.next") == Self.level("Level 2, band 1, campaign. " + Self.cleaveText))
    }

    @Test func oneActionLeftIsSingular() throws {
        var core: Core = try Self.handCore(budget: 2)
        let split: String = "Split 1: vertical plane 2 across piece (2, 0), cost 2 of 2 energy left."
        #expect(try Self.step(&core, "cell.split", Self.values(Self.piece))
                == Self.state(split + " 0 of 1 target gems exposed, energy 0 of 2 left, committing now would fail, 1 "
                                  + "action left.", "cell.split"))
        #expect(try Self.step(&core, "cell.lift", Self.values(Self.piece))
                == Self.state("Lifted piece (2, 0)." + Self.tail(exposed: 1, energy: 0, wins: true, left: 0),
                              "cell.lift"))
        #expect(Plan.progressTail(core.play) == Self.tail(exposed: 1, energy: 0, wins: true, left: 0))
        let targets: (exposed: Int, total: Int) = Plan.targetsExposed(core.play)
        #expect(targets.exposed == 1 && targets.total == 1)
    }

    @Test func severalRecordsInOneChangePlanTheLast() throws {
        let opening: Core = try Core.opening(number: 1)
        // A stroke: a select and the split.
        var stroke: Core = opening
        try #require(Self.apply(&stroke, "plane.select", [1]) == .accepted)
        try #require(Self.apply(&stroke, "plane.select", [0]) == .accepted)
        try #require(Self.apply(&stroke, "cell.split", Self.values(Self.piece)) == .accepted)
        let split: String = "Split 1: vertical plane 2 across piece (2, 0), cost 2 of 2 energy left."
        #expect(Plan.after(old: opening, new: stroke)
                == Self.state(split + Self.tail(exposed: 0, energy: 0, wins: false, left: 8), "cell.split"))
        // A split and a lift: the lift.
        var both: Core = stroke
        try #require(Self.apply(&both, "cell.lift", Self.values(Self.piece)) == .accepted)
        #expect(Plan.after(old: opening, new: both)
                == Self.state("Lifted piece (2, 0)." + Self.tail(exposed: 1, energy: 0, wins: true, left: 7),
                              "cell.lift"))
        // A lift followed by selections: still the lift.
        var trailing: Core = both
        try #require(Self.apply(&trailing, "plane.select", [2]) == .accepted)
        #expect(Plan.after(old: stroke, new: trailing) == Plan.after(old: stroke, new: both))
        // Selections and a rotation alone plan nothing, together or one by one.
        var turns: Core = opening
        try #require(Self.apply(&turns, "plane.rotate") == .accepted)
        try #require(Self.apply(&turns, "plane.select", [0]) == .accepted)
        #expect(Plan.after(old: opening, new: turns) == Plan.none)
    }

    // MARK: Refusals

    @Test func refusalsOfEveryCodeAreOneSentenceBareAndPrefixed() throws {
        let codes: [String] = ["stage", "action", "budget", "stale", "level", "generation", "locked", "date",
                               "not-whole", "plane", "newer-schema", "malformed", "witness"]
        let texts: [String] = [
            "The level is over: undo a failed commit or go to the next level.",
            "That cannot be done here (off the lattice, bedrock, a lifted piece, a repeated split, an empty side, a "
                + "piece not lifted, the plane already selected, one direction only), or there is nothing to take "
                + "back, undo or redo.",
            "No actions are left: take back a split or a lift, or commit.",
            "The play changed before the action arrived.",
            "The next level could not be made.",
            "The next level could not be made.",
            "That level is not open yet, or there is no next open level.",
            "That date cannot be used.",
            "The values must be whole numbers.",
            "This level has no plane of that number.",
            "That action is not available now.",
            "That action is not available now.",
            "That action is not available now.",
        ]
        #expect(CrystalQuarryError.stage.reasonCode == "r02-g24." + codes[0])
        #expect(CrystalQuarryError.action("x").reasonCode == "r02-g24." + codes[1])
        #expect(CrystalQuarryError.budget.reasonCode == "r02-g24." + codes[2])
        #expect(CrystalQuarryError.stale.reasonCode == "r02-g24." + codes[3])
        #expect(CrystalQuarryError.level("x").reasonCode == "r02-g24." + codes[4])
        #expect(CrystalQuarryError.generation(3).reasonCode == "r02-g24." + codes[5])
        #expect(CrystalQuarryExperienceRule.locked == "r02-g24." + codes[6])
        #expect(CrystalQuarryExperienceRule.date == "r02-g24." + codes[7])
        #expect(CrystalQuarryExperienceRule.notWhole == "r02-g24." + codes[8])
        #expect(CrystalQuarryExperienceRule.plane == "r02-g24." + codes[9])
        #expect(CrystalQuarryError.newerSchema(3).reasonCode == "r02-g24." + codes[10])
        #expect(CrystalQuarryError.malformed("x").reasonCode == "r02-g24." + codes[11])
        #expect(CrystalQuarryError.witness("x").reasonCode == "r02-g24." + codes[12])
        #expect(Plan.rulePrefix == "action.rule.")
        #expect(Plan.defaultRefusalText == "That action is not available now.")
        for index in codes.indices {
            let bare: String = codes[index]
            let expected: Plan = Plan(text: texts[index], kind: .rejection, haptic: .error, trigger: bare)
            let spellings: [String] = [bare, "r02-g24." + bare, "action.rule.r02-g24." + bare]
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
        let controls: [String] = ["play.undo", "cell.split", "plane.select", "plane.select", "level.select",
                                  "level.next", "mode.daily", "mode.daily"]
        let values: [[Double]] = [[], [1.5, 0], [15], [0], [9], [], [2027, 2, 29], [2026, 4, 31]]
        let bare: [String] = ["action", "not-whole", "plane", "action", "locked", "locked", "date", "date"]
        for index in controls.indices {
            let plan: Plan = try Self.refusal(&core, controls[index], values[index])
            #expect(plan == Self.restatedRefusal(bare[index]), "\(controls[index]) \(values[index])")
        }
        // No action left: a split and a lift spend the budget of 2, a second lift is refused.
        var hand: Core = try Self.handCore(budget: 2)
        _ = try Self.step(&hand, "cell.split", Self.values(Self.piece))
        _ = try Self.step(&hand, "cell.lift", Self.values(Self.piece))
        #expect(try Self.refusal(&hand, "cell.lift", [0, 0]) == Self.restatedRefusal("budget"))
        // The level is over after a failed commit: a split is refused.
        var failed: Core = try Core.opening(number: 1)
        _ = try Self.step(&failed, "quarry.commit")
        try #require(failed.play.stage == .failed)
        #expect(try Self.refusal(&failed, "cell.split", Self.values(Self.piece)) == Self.restatedRefusal("stage"))
    }

    // MARK: Wins

    @Test func wonPlaysInEveryModeNameTheActionsAndStarsWhereAwarded() throws {
        let opening: Core = try Core.opening(number: 1)
        let modes: [String] = ["mode.campaign", "mode.practice", "mode.daily"]
        let modeValues: [[Double]] = [[], [], [2026, 1, 1]]
        let texts: [String] = [
            Self.wonText + " Level won spending 2 actions, 3 of 3 stars.",
            Self.wonText + " Level won spending 2 actions.",
            Self.wonText + " Level won spending 2 actions, 3 of 3 stars.",
        ]
        for index in modes.indices {
            var core: Core = opening
            try #require(Self.apply(&core, modes[index], modeValues[index]) == .accepted)
            try #require(core.levelNumber == 1)
            _ = try Self.step(&core, "cell.split", Self.values(Self.piece))
            _ = try Self.step(&core, "cell.lift", Self.values(Self.piece))
            let before: Core = core
            let plan: Plan = try Self.step(&core, "quarry.commit")
            #expect(plan == Self.won(texts[index]), "\(modes[index])")
            #expect(plan == Self.restated(old: before, new: core))
        }
        // Undone detours count: one detour gives 3 actions and 2 stars, three give 5 actions and 1 star.
        let detours: [Int] = [1, 3]
        let detourTexts: [String] = [
            Self.wonText + " Level won spending 3 actions, 2 of 3 stars.",
            Self.wonText + " Level won spending 5 actions, 1 of 3 stars.",
        ]
        let target: Cell = try Core.level(number: 1).nodes[0].cell
        for index in detours.indices {
            var core: Core = opening
            for _ in 0..<detours[index] {
                _ = try Self.step(&core, "cell.lift", Self.values(target))
                _ = try Self.step(&core, "play.undo")
            }
            _ = try Self.step(&core, "cell.split", Self.values(Self.piece))
            _ = try Self.step(&core, "cell.lift", Self.values(Self.piece))
            #expect(try Self.step(&core, "quarry.commit") == Self.won(detourTexts[index]))
        }
    }

    // MARK: Failures

    /// A core of the catalog brought, through the adapter, to a plan whose commit fails with `wanted`: the opening of
    /// the first level (1 … 100) where one legal move — or, failing that on every level, two — leads there; nil when
    /// none does.
    static func failingCore(_ wanted: String) throws -> Core? {
        for depth in 1...2 {
            for number in 1...100 {
                let opening: Core = try Core.opening(number: number)
                if let found = try firstFailing(opening, wanted: wanted, depth: depth) { return found }
            }
        }
        return nil
    }

    /// The first core reached from `core` by `depth` legal moves (each split's plane selected first) whose plan fails
    /// with `wanted`; nil when none.
    static func firstFailing(_ core: Core, wanted: String, depth: Int) throws -> Core? {
        let play: CrystalQuarryPlay = core.play
        let position: CrystalQuarryPuzzle.Position =
            CrystalQuarryPuzzle.Position(plan: play.plan, actionsSpent: play.actionsSpent)
        for move in CrystalQuarryPuzzle(level: play.level).moves(in: position) {
            var next: Core = core
            guard applyMove(&next, move) else { continue }
            if depth == 1 {
                if let failure = next.play.report.failure, cause(failure) == wanted { return next }
            } else if let found = try firstFailing(next, wanted: wanted, depth: depth - 1) {
                return found
            }
        }
        return nil
    }

    /// Applies puzzle `move` to `core` through the adapter (a select of its plane first when needed); whether every
    /// action was accepted.
    static func applyMove(_ core: inout Core, _ move: CrystalQuarryMove) -> Bool {
        switch move {
        case .split(let cell, let plane):
            if plane != core.play.selected {
                guard let index = core.play.level.planes.firstIndex(of: plane) else { return false }
                guard apply(&core, "plane.select", [Double(index)]) == .accepted else { return false }
            }
            return apply(&core, "cell.split", values(cell)) == .accepted
        case .lift(let cell):
            return apply(&core, "cell.lift", values(cell)) == .accepted
        }
    }

    @Test func theOpeningCommitOfLevel1FailsBuried() throws {
        var core: Core = try Core.opening(number: 1)
        #expect(try Self.step(&core, "quarry.commit")
                == Plan(text: "Target (4, 1) buried. " + Self.advice, kind: .outcome, haptic: .warning,
                        trigger: "quarry.commit"))
        #expect(try Self.step(&core, "play.undo")
                == Self.state("Undone." + Self.tail(exposed: 0, energy: 2, wins: false, left: 9), "play.undo"))
        #expect(try Self.step(&core, "play.redo")
                == Plan(text: "Target (4, 1) buried. " + Self.advice, kind: .outcome, haptic: .warning,
                        trigger: "play.redo"))
    }

    @Test(arguments: ["energy", "cleaved", "carried", "collapse", "buried"])
    func failedCommitsOfEveryCauseAnnounceTheExplanation(wanted: String) throws {
        var core: Core = try #require(try Self.failingCore(wanted), "no catalog plan fails with \(wanted)")
        let failure: CrystalQuarryFailure = try #require(core.play.report.failure)
        let level: CrystalQuarryLevel = core.play.level
        let outcome: Plan = Plan(text: Self.explanation(failure, level: level), kind: .outcome, haptic: .warning,
                                 trigger: "quarry.commit")
        let committed: Plan = try Self.step(&core, "quarry.commit")
        #expect(core.play.stage == .failed && core.play.failure == failure)
        #expect(committed == outcome, "\(wanted)")
        #expect(committed.text == core.failureExplanation?.text)
        // An undo out of the failed commit returns to playing: a state with the progress.
        let before: Core = core
        let undo: Plan = try Self.step(&core, "play.undo")
        #expect(undo == Self.state("Undone." + Self.restatedTail(core.play), "play.undo"))
        #expect(undo == Self.restated(old: before, new: core))
        #expect(undo.text?.contains("committing now would fail") == true)
        // The redo commits again to the same failure: the outcome again, from the redo.
        let redo: Plan = try Self.step(&core, "play.redo")
        #expect(redo == Plan(text: outcome.text, kind: .outcome, haptic: .warning, trigger: "play.redo"))
    }

    // MARK: Level and mode changes

    @Test func levelAndModeChangesAnnounceTheLevelBandModeAndTutorial() throws {
        var core: Core = try Core.opening(number: 1)
        #expect(try Self.step(&core, "mode.practice") == Self.level("Level 1, band 1, practice. " + Self.cleaveText))
        #expect(try Self.step(&core, "mode.campaign") == Self.level("Level 1, band 1, campaign. " + Self.cleaveText))
        #expect(CrystalQuarryProgress.dailyLevel(year: 2026, month: 11, day: 29) == 97)
        #expect(try Self.step(&core, "mode.daily", [2026, 11, 29]) == Self.level("Level 97, band 5, daily."))
        #expect(try Self.step(&core, "level.select", [1])
                == Self.level("Level 1, band 1, campaign. " + Self.cleaveText))
        // Dismissing the tutorial plans nothing; reopening the untouched play shows it again (case 3).
        #expect(try Self.step(&core, "tutorial.dismiss") == Plan.none)
        #expect(core.tutorial == .done)
        #expect(try Self.step(&core, "mode.campaign") == Self.level("Level 1, band 1, campaign. " + Self.cleaveText))
        // A reset of a played core reopens the level.
        _ = try Self.step(&core, "cell.split", Self.values(Self.piece))
        let played: Core = core
        core.reset()
        #expect(Plan.after(old: played, new: core) == Self.level("Level 1, band 1, campaign. " + Self.cleaveText))
        #expect(Plan.modeName(.campaign) == "campaign")
        #expect(Plan.modeName(.practice) == "practice")
        #expect(Plan.modeName(.daily(level: 97)) == "daily")
    }

    // MARK: Replay (feature 537)

    /// Applies kernel `action` through its control on `core`'s level; it must be accepted.
    static func play(_ core: inout Core, _ action: CrystalQuarryAction) throws {
        let scripted: ScriptedAction = Core.scripted(action, in: core.play.level)
        try #require(apply(&core, scripted.control, scripted.values) == .accepted, "\(action) was refused")
    }

    @Test func theReplayRefusalsAreOneSentenceBareAndPrefixed() {
        let codes: [String] = ["no-replay", "replay-end", "replay"]
        let texts: [String] = [
            "There is no saved solution to replay for this level.",
            "The replay is over.",
            "Stop the replay first.",
        ]
        #expect(CrystalQuarryExperienceRule.noReplay == "r02-g24." + codes[0])
        #expect(CrystalQuarryExperienceRule.replayEnd == "r02-g24." + codes[1])
        #expect(CrystalQuarryExperienceRule.replay == "r02-g24." + codes[2])
        for index in codes.indices {
            let bare: String = codes[index]
            let expected: Plan = Plan(text: texts[index], kind: .rejection, haptic: .error, trigger: bare)
            let spellings: [String] = [bare, "r02-g24." + bare, "action.rule.r02-g24." + bare]
            for code in spellings {
                #expect(Plan.refused(code: code) == expected, "code \(code)")
                #expect(Plan.refusalText(code: code) == texts[index], "text \(code)")
                #expect(Plan.bareCode(code) == bare, "bare \(code)")
            }
        }
        #expect(Plan.modeName(.replay(level: 97)) == "replay")
    }

    @Test func aReplayIsPlannedLikeItsActionsAndItsWinClaimsNoStars() throws {
        // The campaign plans of level 1's certified split and lift, from its opening.
        var campaign: Core = try Core.opening(number: 1)
        let expectedSplit: Plan = try Self.step(&campaign, "cell.split", Self.values(Self.piece))
        let expectedLift: Plan = try Self.step(&campaign, "cell.lift", Self.values(Self.piece))
        #expect(expectedSplit.trigger == "cell.split" && expectedLift.trigger == "cell.lift")
        var core: Core = campaign
        _ = try Self.step(&core, "quarry.commit")
        try #require(core.canReplay(level: 1))
        // Replay start: a fresh opening in mode replay, the tutorial done.
        #expect(try Self.step(&core, "replay.start", [1]) == Self.level("Level 1, band 1, replay."))
        // Each step is announced and felt like the action it applies, its trigger that action's control.
        #expect(try Self.step(&core, "replay.step") == expectedSplit)
        #expect(try Self.step(&core, "replay.step") == expectedLift)
        // The final step is the commit: the win without stars.
        #expect(try Self.step(&core, "replay.step") == Self.won(Self.wonText + " Level won spending 2 actions."))
        // Refusals in replay read their sentences.
        #expect(try Self.refusal(&core, "replay.step") == Plan(text: "The replay is over.", kind: .rejection,
                                                               haptic: .error, trigger: "replay-end"))
        #expect(try Self.refusal(&core, "level.next") == Plan(text: "Stop the replay first.", kind: .rejection,
                                                              haptic: .error, trigger: "replay"))
        // The sound setting plans nothing, in replay or not.
        let quiet: Core = core
        #expect(Self.apply(&core, "settings.sound", [1]) == .accepted)
        #expect(core.soundOn && Plan.after(old: quiet, new: core) == Plan.none)
        // Replay stop: campaign at the level, with its tutorial.
        #expect(try Self.step(&core, "replay.stop") == Self.level("Level 1, band 1, campaign. " + Self.cleaveText))
        #expect(try Self.refusal(&core, "replay.step")
                == Plan(text: "There is no saved solution to replay for this level.", kind: .rejection,
                        haptic: .error, trigger: "no-replay"))
        #expect(try Self.refusal(&core, "replay.start", [2]).trigger == "no-replay")
    }

    @Test func aReplayedSelectPlansNothingLikeAnyPlaneSelection() throws {
        // Level 3's certified plan begins with a select (its first split is on another plane than the first).
        var core: Core = try Core.opening(number: 3)
        let actions: [CrystalQuarryAction] = Core.certifiedActions(3)
        let first: CrystalQuarryAction = try #require(actions.first)
        guard case .select = first else {
            Issue.record("level 3's plan does not begin with a select: \(actions)")
            return
        }
        for action in actions + [.commit] { try Self.play(&core, action) }
        try #require(core.play.stage == .won)
        #expect(try Self.step(&core, "replay.start", [3]) == Self.level("Level 3, band 1, replay."))
        #expect(try Self.step(&core, "replay.step") == Plan.none)
        #expect(core.replayPosition == 1)
        let split: Plan = try Self.step(&core, "replay.step")
        #expect(split.trigger == "cell.split" && split.kind == .state && split.haptic == .selection)
    }

    // MARK: Nothing to say

    @Test func presentationAndAnUnchangedCorePlanNothing() throws {
        var core: Core = try Core.opening(number: 1)
        #expect(Plan.after(old: core, new: core) == Plan.none)
        _ = try Self.step(&core, "cell.split", Self.values(Self.piece))
        var view: Core = core
        view.inspect(Cell(column: 4, row: 1))
        view.setPreview([.lift(Self.piece)])
        view.setQualityTier(2)
        view.noteShown(time: 3)
        #expect(Plan.after(old: core, new: view) == Plan.none)
        #expect(Plan.none == Plan(text: nil, kind: nil, haptic: nil, trigger: ""))
    }

    @Test func aRevealedHintIsAStateWithoutHaptic() throws {
        #expect(Plan.hint(text: "Lift piece (2, 0)")
                == Plan(text: "Lift piece (2, 0)", kind: .state, haptic: nil, trigger: "hint"))
        let core: Core = try Core.opening(number: 1)
        let hint: CrystalQuarryHint = try #require(core.hint(level: 3))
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
        let plans: [Plan] = [Plan.none, Self.state("Undone.", "play.undo"), Plan.refused(code: "r02-g24.budget"),
                             Self.level("Level 4, band 1, campaign."), Plan.hint(text: "Lift a piece")]
        for plan in plans {
            let entry: CrystalQuarryFeedbackEntry = CrystalQuarryFeedbackEntry(plan)
            #expect(entry.kind == plan.kind && entry.text == plan.text && entry.haptic == plan.haptic
                    && entry.trigger == plan.trigger)
        }
    }

    // MARK: Summary

    @Test func theSummaryElementReadsActionsProgressVerdictCursorPlaneAndLevel() throws {
        var core: Core = try Core.opening(number: 1)
        #expect(Plan.summaryText(core: core, cursor: Self.piece)
                == "9 actions left. Targets exposed 0 of 1; seams exposed 0 of 6; 4 pieces, all supported; energy 2 "
                + "of 2 left. Committing now would fail: target (4, 1) buried. Cursor: (2, 0): chunk 3, piece (2, 0), "
                + "exposed, supported. Plane: plane 1 of 3, vertical plane 2. Level 1, band 1.")
        _ = try Self.step(&core, "cell.split", Self.values(Self.piece))
        _ = try Self.step(&core, "cell.lift", Self.values(Self.piece))
        let won: String = Plan.summaryText(core: core, cursor: Cell(column: 20, row: 2))
        #expect(won.hasPrefix("7 actions left. Targets exposed 1 of 1; "))
        #expect(won.contains("; energy 0 of 2 left. Committing now would win. Cursor: (20, 2): off the lattice. "))
        #expect(won.hasSuffix("Plane: plane 1 of 3, vertical plane 2. Level 1, band 1."))
        var hand: Core = try Self.handCore(budget: 2)
        _ = try Self.step(&hand, "cell.split", Self.values(Self.piece))
        #expect(Plan.summaryText(core: hand, cursor: Self.piece).hasPrefix("1 action left. Targets exposed 0 of 1; "))
        #expect(Plan.summaryText(core: hand, cursor: Self.piece).hasSuffix("Level 4, band 1."))
    }

    // MARK: Seeded scripts

    /// The levels the eight scripts start on, one or two per band.
    static let scriptLevels: [Int] = [1, 14, 27, 40, 53, 66, 79, 92]

    /// The plans of a seeded script of 25 changes from the opening of `number` (seed `seed`): selections, rotations,
    /// legal moves while playing (a split's select and split as one change; an undo out of a failed play instead),
    /// splits at random cells, take-backs, put-backs, commits, undos, redos and, now and then, a mode change; a won
    /// play is reset. Each accepted change's plan is
    /// compared with the restated plan and each refusal's with the restated refusal.
    static func scriptedPlans(number: Int, seed: UInt64) throws -> [Plan] {
        var random: SeededRandom = SeededRandom(seed: seed)
        var core: Core = try Core.opening(number: number)
        var plans: [Plan] = []
        for index in 0..<25 {
            let old: Core = core
            let level: CrystalQuarryLevel = core.play.level
            var result: ActionResult = .accepted
            if core.play.stage == .won {
                core.reset()
            } else {
                let pick: Int = random.int(0...11)
                switch pick {
                case 0: result = apply(&core, "plane.select", [Double(random.int(0...level.planes.count))])
                case 1: result = apply(&core, "plane.rotate")
                case 2, 3, 4:
                    let position: CrystalQuarryPuzzle.Position =
                        CrystalQuarryPuzzle.Position(plan: core.play.plan, actionsSpent: core.play.actionsSpent)
                    let moves: [CrystalQuarryMove] = CrystalQuarryPuzzle(level: level).moves(in: position)
                    if core.play.stage != .playing {
                        result = apply(&core, "play.undo")
                    } else if moves.isEmpty {
                        result = apply(&core, "quarry.commit")
                    } else {
                        let accepted: Bool = applyMove(&core, moves[random.int(0...(moves.count - 1))])
                        #expect(accepted, "script \(seed) step \(index): a legal move was refused")
                    }
                case 5:
                    let cell: Cell = Cell(column: random.int(0...level.width), row: random.int(0...(level.height - 1)))
                    result = apply(&core, "cell.split", values(cell))
                case 6: result = apply(&core, "plan.unsplit")
                case 7:
                    let lifts: [Cell] = core.play.plan.lifts
                    let cell: Cell = lifts.isEmpty ? Cell(column: random.int(0...(level.width - 1)), row: 0)
                        : lifts[random.int(0...(lifts.count - 1))]
                    result = apply(&core, "cell.unlift", values(cell))
                case 8: result = apply(&core, "quarry.commit")
                case 9: result = apply(&core, "play.undo")
                case 10: result = apply(&core, "play.redo")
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
