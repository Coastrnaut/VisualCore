// StarlightSurveyorsScenarios — feature 543 (R02-G25-03) T-R02G2503-002 (FR-R02G2503-005, 008; SC-R02G2503-004;
// clarification Q4; research R16). The scenarios the verification runner plays for Starlight Surveyors, a round-two
// game, all short (owner rule of 2026-11-13), on the pattern of Crystal Quarry's (feature 533):
//   - the nine standard scenarios and the two a game needs (`full-playthrough`, `hero`), prepared with seed 0, which
//     opens certified level 1 (`seed % 100 + 1`);
//   - the 80 acceptance scenarios `acceptance-001` … `acceptance-080`, one per row R2-G25-QA-001 … 080 of the archived
//     acceptance matrix (docs/archive/planning/rounds/round2.md, section 6.25.19), each with the seed of its level; the
//     row's archived title (area and condition, verbatim) is ``acceptanceTitle(_:)``;
//   - three fixtures: `fixture-level-1-solved` (the witness plan of level 1 and the commit, outcome `won`),
//     `fixture-commit-fails` (the opening commit, outcome `failed`: nothing is locked, so it fails `unfinished`) and
//     `fixture-undo-redo` (the probe action, its undo and its redo).
// Every certified action comes from the generated level's minimal plan (`StarlightSurveyorsGeneratedLevel.solution
// .actions` without its commit, equal to the stored witness `docs/games/starlight-surveyors/levels/NNN.witness.json`
// without its commit — level 1: turn x +1, turn z −1, zoom −1, lock), so a regenerated catalog cannot leave a stale
// script; the plan is won by its actions followed by `alignment.commit`. Witness actions map to controls one for one:
// `turn(axis, step)` → `gimbal.turn [axis, step]`, `zoom(step)` → `zoom.step [step]`, `lock` → `checkpoint.lock`,
// `unlock` → `checkpoint.unlock`, `commit` → `alignment.commit`. Only the commit ends the play. The probe action is
// the plan's first action, else the first legal move at the opening in the rules' move order
// (`StarlightSurveyorsPuzzle.moves`: turns x, y, z each down then up, zoom down then up, then lock); the second action
// is the plan's second action when the probe is its first, else the first legal move after the probe. The two input
// actions are the probe and the second action; input-response, save-restore and reset play both and undo the second;
// completion plays the witness plan of level 1 and the commit and expects `won`; full-playthrough wins levels 1, 2 and
// 3 with `level.next` between them; hero plays the witness plan of level 1 and the commit (won, every checkpoint
// locked, drawn at f = 1); rejection refuses values outside the declared ranges, fractional values, steps of 0
// (`r02-g25.step`), actions the kernel refuses (a turn of a fixed gimbal, a zoom past the end of the list, an unlock
// with none locked, an undo or redo with nothing to revert) and wrong value counts (never an undeclared control: the
// content audit forbids one in a manifest).
//
// The acceptance rows name level (7 · (r − 1) + 82) mod 100 + 1 (083, 090, 097, 004, 011, … for rows 1 … 80), so the
// 80 rows visit 80 distinct levels (7 is prime to 100), each opened with seed `level − 1`. The rows come in eight
// families of ten (the matrix's areas, used for the titles); every row plays the matrix's legal command by (r − 1) mod
// 5 and then its paired illegal condition, as the matrix pairs them (a the level's first turnable gimbal; s = 1, or −1
// when a is y at +17):
//   0  commit alignment — the witness plan and `alignment.commit` (won), then viewpoint affects win —
//      `gimbal.turn [a, 1]` after the level ended, refused `r02-g25.stage`;
//   1  rotate observatory — `gimbal.turn [a, s]`, then bright rays obscure aperture — `checkpoint.unlock` with no
//      checkpoint locked, refused `r02-g25.action`;
//   2  align aperture — `zoom.step [1]` below the largest listed zoom, `zoom.step [−1]` at it, `checkpoint.lock` on a
//      level with one zoom, then gimbal lock from Euler controls — `gimbal.turn [1, 18]`, a jump of gimbal y to ±90°,
//      refused `action.out-of-range`;
//   3  move sightline — the witness plan's first action, then negative depth projection — `zoom.step [0]`, a zoom of
//      factor zero, refused `r02-g25.step`;
//   4  inspect parallax — `checkpoint.lock` then `checkpoint.unlock` (nothing spent, the opening digest back), then
//      unreachable target ray — turns of gimbal a alternating s and −s that spend the whole budget, then one more,
//      refused `r02-g25.budget` (the kernel checks legality before the budget, and the alternation keeps y in ±17).
// Feature 545 (R02-G25-05) T-R02G2505-004 (clarifications Q4, Q5; research R11, R12): the digests are now schema 2's
// ("…v2": level, play, progress and mode), and `level.next` moves to the next open level, which full-playthrough's
// campaign wins open before each `level.next` (``moveOnEntries(_:)``); `nextLevel(after:)` no longer wraps (nil after
// level 100), and a script that moves on from level 100 sees `level.next` refused `r02-g25.locked` and chooses level 1
// with `level.select [1]`; a script that moves past a level first wins its certified plan and the commit (an unwon
// level opens nothing; no acceptance row moves past its level). Rejection also refuses the progression controls'
// values: wrong value counts (`level.select`, `mode.daily`, `mode.practice`, `mode.campaign`, `tutorial.dismiss`), values
// outside the declared ranges (level 0 and 101; year 0, month 13, day 32), fractional values (`r02-g25.not-whole`), a
// locked level and `level.next` from the fresh level 1 (`r02-g25.locked`) and impossible dates (`r02-g25.date`). The
// manifest is regenerated by the lead (`UPDATE_SCENARIO_MANIFEST=1`).
// Feature 547 (R02-G25-07) T-R02G2507-003: digests are schema 3's ("…v3": the progress with its traces), wins store
// their traces, and rejection also refuses the replay and sound controls' wrong value counts (`replay.start`,
// `replay.step`, `replay.stop`, `settings.sound`); the manifest is regenerated by the lead
// (`UPDATE_SCENARIO_MANIFEST=1`).
// The expected digests and outcomes are derived by playing the entries on a core exactly as the engine plays them; the
// tests replay every scenario through `ExperienceEngine`. No clock, no random source.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import VisualCoreExperience

extension StarlightSurveyorsExperienceCore {
    /// The seed of every standard scenario: it opens certified level 1.
    public static let manifestSeed: UInt64 = 0
    /// The round of the game in the scenario manifest.
    public static let manifestRound: Int = 2
    /// The levels `full-playthrough` wins in order, with `level.next` between them (each campaign win opens the next
    /// level, so `level.next` reaches it; feature 545).
    public static let playthroughLevels: [Int] = [1, 2, 3]
    /// The number of acceptance rows (R2-G25-QA-001 … 080).
    public static let acceptanceRows: Int = 80
    /// The rows of one acceptance family (the matrix's areas come in blocks of ten).
    public static let acceptanceFamilySize: Int = 10
    /// The archived matrix's eight areas, in row order (round2.md section 6.25.19, verbatim).
    public static let acceptanceAreas: [String] = [
        "Truth and state transitions", "Solver witness and rejection", "Numeric and geometry edge",
        "Touch and camera semantics", "Rendering and shaders", "Accessibility and safety", "Persistence and replay",
        "Integration, privacy and devices",
    ]
    /// The archived matrix's ten conditions, by (row − 1) mod 10 (round2.md section 6.25.19, verbatim).
    public static let acceptanceConditions: [String] = [
        "fresh install and zero-history start", "mid-level save/resume", "boundary minimum control",
        "boundary maximum control", "repeated rapid input", "input interrupted by app background",
        "language and larger text layout", "high-contrast/reduce-motion enabled", "all puzzle controls exercised",
        "resume after an app process kill",
    ]
    /// The matrix's five legal commands, by (row − 1) mod 5 (round2.md section 6.25.19, verbatim).
    public static let acceptanceCommands: [String] = [
        "commit alignment", "rotate observatory", "align aperture", "move sightline", "inspect parallax",
    ]
    /// The matrix's five illegal conditions, paired with the commands by (row − 1) mod 5 (verbatim).
    public static let acceptanceIllegal: [String] = [
        "viewpoint affects win", "bright rays obscure aperture", "gimbal lock from Euler controls",
        "negative depth projection", "unreachable target ray",
    ]

    /// The result code of an accepted action.
    static let acceptedCode: String = "accepted"
    /// The engine's code for a value outside its declared range.
    static let outOfRangeCode: String = "action.out-of-range"
    /// The engine's code for a wrong number of values.
    static let wrongCountCode: String = "action.wrong-value-count"
    /// The code of a fractional axis or step.
    static let notWholeCode: String = "action.rule." + StarlightSurveyorsExperienceRule.notWhole
    /// The code of a step of 0 (`gimbal.turn`, `zoom.step`).
    static let stepCode: String = "action.rule." + StarlightSurveyorsExperienceRule.step
    /// The code of the kernel's action refusal (a turn of a fixed gimbal or of y past ±17, a zoom past either end of
    /// the list, a lock with every checkpoint locked, an unlock with none, nothing to undo or redo).
    static let kernelActionCode: String = "action.rule." + StarlightSurveyorsError.action("").reasonCode
    /// The code of the kernel's stage refusal (an action or commit outside stage `playing`, an undo of a won play).
    static let stageCode: String = "action.rule." + StarlightSurveyorsError.stage.reasonCode
    /// The code of the kernel's budget refusal (a turn or zoom with no action left).
    static let budgetCode: String = "action.rule." + StarlightSurveyorsError.budget.reasonCode
    /// The code of the adapter's locked refusal (a level not yet open, no next open level; never a payment gate;
    /// feature 545).
    static let lockedCode: String = "action.rule." + StarlightSurveyorsExperienceRule.locked
    /// The code of the adapter's impossible-date refusal (`mode.daily`, feature 545).
    static let dateCode: String = "action.rule." + StarlightSurveyorsExperienceRule.date

    /// The eight acceptance families, in row order: rows 10 × f + 1 … 10 × f + 10 belong to family f (the matrix's
    /// areas; every row plays its command and its illegal condition).
    public enum AcceptanceFamily: Int, CaseIterable, Sendable {
        /// Rows 1 … 10: truth and state transitions.
        case truth
        /// Rows 11 … 20: solver witness and rejection.
        case witness
        /// Rows 21 … 30: numeric and geometry edges.
        case numeric
        /// Rows 31 … 40: touch and camera semantics.
        case touch
        /// Rows 41 … 50: rendering and shaders.
        case rendering
        /// Rows 51 … 60: accessibility and safety.
        case accessibility
        /// Rows 61 … 70: persistence and replay.
        case persistence
        /// Rows 71 … 80: integration, privacy and devices.
        case integration
    }

    /// One accepted entry of `control` with `values` after `steps` steps.
    static func acceptedEntry(_ control: String, _ values: [Double] = [], steps: Int = 1) -> ScenarioStep {
        ScenarioStep(steps: steps, action: ScriptedAction(control, values), result: acceptedCode)
    }

    /// One refused entry of `control` with `values`, expecting `result`, after `steps` steps.
    static func refusedEntry(_ control: String, _ values: [Double], _ result: String, steps: Int = 0) -> ScenarioStep {
        ScenarioStep(steps: steps, action: ScriptedAction(control, values), result: result)
    }

    /// The control and values that issue a kernel action.
    static func scripted(_ action: StarlightSurveyorsAction) -> ScriptedAction {
        switch action {
        case .turn(let axis, let step):
            ScriptedAction("gimbal.turn", [Double(axis.rawValue), Double(step.rawValue)])
        case .zoom(let step): ScriptedAction("zoom.step", [Double(step.rawValue)])
        case .lock: ScriptedAction("checkpoint.lock", [])
        case .unlock: ScriptedAction("checkpoint.unlock", [])
        case .commit: ScriptedAction("alignment.commit", [])
        }
    }

    /// The accepted entry of a kernel action.
    static func actionEntry(_ action: StarlightSurveyorsAction, steps: Int = 1) -> ScenarioStep {
        ScenarioStep(steps: steps, action: scripted(action), result: acceptedCode)
    }

    /// The refused entry of a kernel action, expecting `result`.
    static func refusedAction(_ action: StarlightSurveyorsAction, _ result: String) -> ScenarioStep {
        ScenarioStep(steps: 1, action: scripted(action), result: result)
    }

    /// The accepted entry of the commit.
    static func commitEntry() -> ScenarioStep { acceptedEntry("alignment.commit") }

    /// The certified level and plan of manifest number `number`; nil when it cannot be generated.
    static func certified(_ number: Int) -> StarlightSurveyorsGeneratedLevel? {
        try? generated(number: number)
    }

    /// The witness plan's actions of manifest number `number` (the commit not included); empty when the level cannot
    /// be generated.
    public static func certifiedActions(_ number: Int) -> [StarlightSurveyorsAction] {
        guard let solution = certified(number)?.solution else { return [] }
        var actions: [StarlightSurveyorsAction] = []
        for action in solution.actions where action != .commit { actions.append(action) }
        return actions
    }

    /// The entries of `actions`.
    static func entries(_ actions: [StarlightSurveyorsAction]) -> [ScenarioStep] {
        var list: [ScenarioStep] = []
        for action in actions { list.append(actionEntry(action)) }
        return list
    }

    /// The entries that win manifest number `number`: its witness plan, then the commit; empty when the level cannot
    /// be generated.
    public static func winningEntries(_ number: Int) -> [ScenarioStep] {
        guard certified(number) != nil else { return [] }
        return entries(certifiedActions(number)) + [commitEntry()]
    }

    /// Certifies the levels of `numbers` concurrently into the process cache (certification is pure and
    /// deterministic), so building the manifest's 80 acceptance scenarios stays short.
    static func prewarm(_ numbers: [Int]) {
        DispatchQueue.concurrentPerform(iterations: numbers.count) { (index: Int) -> Void in
            _ = try? generated(number: numbers[index])
        }
    }

    /// The opening play of manifest number `number` (begun, past its tutorial); nil when it cannot be generated.
    static func openingPlay(_ number: Int) -> StarlightSurveyorsPlay? {
        guard let level = certified(number)?.level else { return nil }
        return try? freshPlay(of: level)
    }

    /// The play action a puzzle move stands for: `turn(axis, step)`, `zoom(step)` or `lock`.
    static func action(of move: StarlightSurveyorsMove) -> StarlightSurveyorsAction {
        switch move {
        case .turn(let axis, let step): .turn(axis, step)
        case .zoom(let step): .zoom(step)
        case .lock: .lock
        }
    }

    /// The legal actions of `play` in the rules' order (`StarlightSurveyorsPuzzle.moves`); empty outside stage
    /// `playing`.
    static func legalActions(_ play: StarlightSurveyorsPlay) -> [StarlightSurveyorsAction] {
        guard play.stage == .playing else { return [] }
        let position: StarlightSurveyorsPuzzle.Position = StarlightSurveyorsPuzzle.Position(
            pose: play.pose, locks: play.locks, actionsSpent: play.actionsSpent)
        var actions: [StarlightSurveyorsAction] = []
        for move in StarlightSurveyorsPuzzle(level: play.level).moves(in: position) {
            actions.append(action(of: move))
        }
        return actions
    }

    /// `play` after `action`, applied with its current fingerprint; nil when the kernel refuses it.
    static func after(_ play: StarlightSurveyorsPlay, _ action: StarlightSurveyorsAction) -> StarlightSurveyorsPlay? {
        var next: StarlightSurveyorsPlay = play
        do throws(StarlightSurveyorsError) {
            try next.apply(action, expecting: next.fingerprint)
        } catch {
            return nil
        }
        return next
    }

    /// The probe action of manifest number `number`: the witness plan's first action, else the first legal move at the
    /// opening; nil when there is none.
    public static func probeAction(_ number: Int) -> StarlightSurveyorsAction? {
        guard let play = openingPlay(number) else { return nil }
        var candidates: [StarlightSurveyorsAction] = []
        if let first = certifiedActions(number).first { candidates.append(first) }
        candidates += legalActions(play)
        for candidate in candidates where after(play, candidate)?.stage == .playing { return candidate }
        return nil
    }

    /// The second action of manifest number `number`: the witness plan's second action when the probe is its first,
    /// else the first legal move after the probe; nil when there is none.
    public static func secondAction(_ number: Int) -> StarlightSurveyorsAction? {
        guard let play = openingPlay(number), let probe = probeAction(number), let moved = after(play, probe) else {
            return nil
        }
        let plan: [StarlightSurveyorsAction] = certifiedActions(number)
        var candidates: [StarlightSurveyorsAction] = []
        if plan.count >= 2 && plan[0] == probe { candidates.append(plan[1]) }
        candidates += legalActions(moved)
        for candidate in candidates where after(moved, candidate)?.stage == .playing { return candidate }
        return nil
    }

    /// The input actions on the opening level: the probe action, then the second action; empty when there is none.
    public static var inputActions: [StarlightSurveyorsAction] {
        let number: Int = levelNumber(forSeed: manifestSeed)
        guard let probe = probeAction(number), let second = secondAction(number) else { return [] }
        return [probe, second]
    }

    /// The actions of input-response, save-restore and reset: the ``inputActions``, then the last undone.
    public static var inputEntries: [ScenarioStep] {
        let actions: [StarlightSurveyorsAction] = inputActions
        guard !actions.isEmpty else { return [] }
        var list: [ScenarioStep] = []
        for action in actions { list.append(actionEntry(action, steps: 10)) }
        list.append(acceptedEntry("play.undo", steps: 10))
        return list
    }

    /// The entries of completion: the witness plan of the opening level and the commit.
    public static var completionEntries: [ScenarioStep] {
        winningEntries(levelNumber(forSeed: manifestSeed))
    }

    /// The entries of full-playthrough: the witness plans of ``playthroughLevels``, each with its commit, with
    /// ``moveOnEntries(_:)`` (`level.next`) between them.
    public static var playthroughEntries: [ScenarioStep] {
        var list: [ScenarioStep] = []
        for (index, number) in playthroughLevels.enumerated() {
            if index > 0 { list += moveOnEntries(playthroughLevels[index - 1]) }
            let winning: [ScenarioStep] = winningEntries(number)
            guard !winning.isEmpty else { return [] }
            list += winning
        }
        return list
    }

    /// The entries of hero: the witness plan of the opening level and the commit (won, every checkpoint locked; the
    /// frame checks draw it settled at f = 1).
    public static var heroEntries: [ScenarioStep] {
        winningEntries(levelNumber(forSeed: manifestSeed))
    }

    /// The entries of `fixture-commit-fails`: the opening commit of level 1 (nothing locked, so it fails
    /// `unfinished`).
    public static var commitFailsEntries: [ScenarioStep] {
        guard certified(levelNumber(forSeed: manifestSeed)) != nil else { return [] }
        return [commitEntry()]
    }

    /// The entries of `fixture-undo-redo`: the probe action, its undo and its redo.
    public static var undoRedoEntries: [ScenarioStep] {
        guard let probe = probeAction(levelNumber(forSeed: manifestSeed)) else { return [] }
        return [actionEntry(probe), acceptedEntry("play.undo"), acceptedEntry("play.redo")]
    }

    /// The first gimbal `level` holds fixed (ascending axis); nil when all three turn.
    static func fixedAxis(_ level: StarlightSurveyorsLevel) -> StarlightSurveyorsAxis? {
        for axis in StarlightSurveyorsAxis.allCases where !level.turnable.contains(axis) { return axis }
        return nil
    }

    /// The entries of rejection, from the opening state of level 1 (see the file header).
    public static var rejectionEntries: [ScenarioStep] {
        guard let play = openingPlay(levelNumber(forSeed: manifestSeed)) else { return [] }
        let level: StarlightSurveyorsLevel = play.level
        let highAxis: Double = Double(axisRange.upperBound + 1)
        let highStep: Double = Double(stepRange.upperBound + 1)
        let lowStep: Double = Double(stepRange.lowerBound - 1)
        var list: [ScenarioStep] = [
            refusedEntry("gimbal.turn", [highAxis, 1], outOfRangeCode),
            refusedEntry("gimbal.turn", [-1, 1], outOfRangeCode),
            refusedEntry("gimbal.turn", [0, highStep], outOfRangeCode),
            refusedEntry("gimbal.turn", [0, lowStep], outOfRangeCode),
            refusedEntry("gimbal.turn", [1, 18], outOfRangeCode),
            refusedEntry("zoom.step", [highStep], outOfRangeCode),
            refusedEntry("zoom.step", [lowStep], outOfRangeCode),
            refusedEntry("gimbal.turn", [0.5, 1], notWholeCode),
            refusedEntry("gimbal.turn", [0, 0.5], notWholeCode),
            refusedEntry("zoom.step", [0.5], notWholeCode),
            refusedEntry("zoom.step", [-0.5], notWholeCode),
            refusedEntry("gimbal.turn", [0, 0], stepCode),
            refusedEntry("gimbal.turn", [1, 0], stepCode),
            refusedEntry("gimbal.turn", [2, 0], stepCode),
            refusedEntry("zoom.step", [0], stepCode),
            refusedEntry("checkpoint.unlock", [], kernelActionCode),
            refusedEntry("play.undo", [], kernelActionCode),
            refusedEntry("play.redo", [], kernelActionCode),
        ]
        if let fixed = fixedAxis(level) {
            list.append(refusedEntry("gimbal.turn", [Double(fixed.rawValue), 1], kernelActionCode))
            list.append(refusedEntry("gimbal.turn", [Double(fixed.rawValue), -1], kernelActionCode))
        }
        if level.zooms.first == play.pose.zoom { list.append(refusedEntry("zoom.step", [-1], kernelActionCode)) }
        if level.zooms.last == play.pose.zoom { list.append(refusedEntry("zoom.step", [1], kernelActionCode)) }
        list += [
            refusedEntry("gimbal.turn", [], wrongCountCode),
            refusedEntry("gimbal.turn", [0], wrongCountCode),
            refusedEntry("gimbal.turn", [0, 1, 1], wrongCountCode),
            refusedEntry("zoom.step", [], wrongCountCode),
            refusedEntry("zoom.step", [1, 1], wrongCountCode),
            refusedEntry("checkpoint.lock", [1], wrongCountCode),
            refusedEntry("checkpoint.unlock", [1], wrongCountCode),
            refusedEntry("alignment.commit", [1], wrongCountCode),
            refusedEntry("play.undo", [1], wrongCountCode),
            refusedEntry("play.redo", [1], wrongCountCode),
            refusedEntry("level.next", [1], wrongCountCode),
            // Feature 545: the progression controls.
            refusedEntry("level.select", [], wrongCountCode),
            refusedEntry("level.select", [1, 1], wrongCountCode),
            refusedEntry("mode.daily", [2026, 1], wrongCountCode),
            refusedEntry("mode.daily", [2026, 1, 1, 1], wrongCountCode),
            refusedEntry("mode.practice", [1], wrongCountCode),
            refusedEntry("mode.campaign", [1], wrongCountCode),
            refusedEntry("tutorial.dismiss", [1], wrongCountCode),
            // Feature 547: the replay and sound controls.
            refusedEntry("replay.start", [], wrongCountCode),
            refusedEntry("replay.step", [1], wrongCountCode),
            refusedEntry("replay.stop", [1], wrongCountCode),
            refusedEntry("settings.sound", [], wrongCountCode),
            refusedEntry("level.select", [Double(levelNumbers.lowerBound - 1)], outOfRangeCode),
            refusedEntry("level.select", [Double(levelNumbers.upperBound + 1)], outOfRangeCode),
            refusedEntry("mode.daily", [0, 1, 1], outOfRangeCode),
            refusedEntry("mode.daily", [2026, 13, 1], outOfRangeCode),
            refusedEntry("mode.daily", [2026, 1, 32], outOfRangeCode),
            refusedEntry("level.select", [1.5], notWholeCode),
            refusedEntry("mode.daily", [2026, 1.5, 1], notWholeCode),
            refusedEntry("level.select", [2], lockedCode),
            refusedEntry("level.next", [], lockedCode),
            refusedEntry("mode.daily", [2027, 2, 29], dateCode),
            refusedEntry("mode.daily", [2026, 4, 31], dateCode),
        ]
        return list
    }

    /// The level of acceptance row `row` (1 … 80): (7 · (row − 1) + 82) mod 100 + 1, the levels the archived rows
    /// name (083, 090, 097, 004, 011, …).
    public static func acceptanceLevel(_ row: Int) -> Int { (7 * (row - 1) + 82) % 100 + 1 }

    /// The level of each acceptance row, in row order: 80 distinct levels.
    public static var acceptanceLevels: [Int] {
        var levels: [Int] = []
        for row in 1...acceptanceRows { levels.append(acceptanceLevel(row)) }
        return levels
    }

    /// `number` written with at least three digits.
    static func threeDigits(_ number: Int) -> String {
        let digits: String = String(number)
        return String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// The scenario name of acceptance row `row` (1 … 80): `acceptance-001` … `acceptance-080` (the validator counts
    /// the `acceptance-` prefix; names are lower case, so the archived title is ``acceptanceTitle(_:)``).
    public static func acceptanceName(_ row: Int) -> String { "acceptance-" + threeDigits(row) }

    /// The archived matrix id of acceptance row `row` (1 … 80): `R2-G25-QA-001` … `R2-G25-QA-080`.
    public static func acceptanceRowID(_ row: Int) -> String { "R2-G25-QA-" + threeDigits(row) }

    /// The archived title of acceptance row `row` (1 … 80), verbatim: its area and its condition, for example
    /// "Truth and state transitions: fresh install and zero-history start" for row 1.
    public static func acceptanceTitle(_ row: Int) -> String {
        let area: String = acceptanceAreas[min(max((row - 1) / acceptanceFamilySize, 0), acceptanceAreas.count - 1)]
        let condition: String = acceptanceConditions[((row - 1) % acceptanceConditions.count
                                                      + acceptanceConditions.count) % acceptanceConditions.count]
        return area + ": " + condition
    }

    /// The family of acceptance row `row` (1 … 80).
    public static func acceptanceFamily(_ row: Int) -> AcceptanceFamily {
        AcceptanceFamily(rawValue: (row - 1) / acceptanceFamilySize) ?? .integration
    }

    /// The command of acceptance row `row`: (row − 1) mod 5, an index into ``acceptanceCommands``.
    public static func acceptanceCommand(_ row: Int) -> Int { ((row - 1) % 5 + 5) % 5 }

    /// The seed that opens level `number`: `number − 1` (``levelNumber(forSeed:)`` gives `seed % 100 + 1`).
    public static func seed(forLevel number: Int) -> UInt64 { UInt64(max(number - 1, 0)) }

    /// The level `level.next` reaches from level `number` once `number` is won in the campaign: `number + 1`, the level
    /// the win opened; nil after level 100 (no wrap since feature 545: `level.next` from 100 is refused
    /// `r02-g25.locked`).
    public static func nextLevel(after number: Int) -> Int? {
        number < levelNumbers.upperBound ? number + 1 : nil
    }

    /// The entries that move a script from its won campaign play of level `number` on: `level.next` to
    /// ``nextLevel(after:)``; from level 100, whose `level.next` is refused ``lockedCode``, that refusal and then
    /// level 1 chosen with `level.select [1]` (feature 545). The caller first wins `number`'s certified plan and the
    /// commit.
    public static func moveOnEntries(_ number: Int) -> [ScenarioStep] {
        guard nextLevel(after: number) == nil else { return [acceptedEntry("level.next")] }
        return [refusedEntry("level.next", [], lockedCode, steps: 1),
                acceptedEntry("level.select", [Double(levelNumbers.lowerBound)])]
    }

    /// The first turnable gimbal of `level` (every level has one) and the step s of its rows: 1, or −1 when that
    /// gimbal is y standing at +17 in `play`.
    static func rowTurn(_ play: StarlightSurveyorsPlay) -> (axis: StarlightSurveyorsAxis, step: Int) {
        let axis: StarlightSurveyorsAxis = play.level.turnable.first ?? .x
        let step: Int = axis == .y && play.pose.y == StarlightSurveyorsPose.tilts.upperBound ? -1 : 1
        return (axis, step)
    }

    /// The align aperture command on `play`: `zoom.step [1]` below the largest listed zoom, `zoom.step [−1]` at it,
    /// `checkpoint.lock` on a level with one zoom.
    static func alignCommand(_ play: StarlightSurveyorsPlay) -> ScenarioStep {
        let zooms: [Int] = play.level.zooms
        if zooms.count <= 1 { return acceptedEntry("checkpoint.lock") }
        return acceptedEntry("zoom.step", [play.pose.zoom == zooms.last ? -1 : 1])
    }

    /// The entries of acceptance row `row` (1 … 80) on its level (see the file header); empty when the level cannot be
    /// generated or the row cannot be scripted.
    public static func acceptanceEntries(row: Int) -> [ScenarioStep] {
        let number: Int = acceptanceLevel(row)
        guard let play = openingPlay(number) else { return [] }
        let turn: (axis: StarlightSurveyorsAxis, step: Int) = rowTurn(play)
        let axis: Double = Double(turn.axis.rawValue)
        switch acceptanceCommand(row) {
        case 0:   // commit alignment — viewpoint affects win: a turn after the level ended
            let winning: [ScenarioStep] = winningEntries(number)
            guard !winning.isEmpty else { return [] }
            return winning + [refusedEntry("gimbal.turn", [axis, 1], stageCode, steps: 1)]
        case 1:   // rotate observatory — bright rays obscure aperture: an unlock with nothing locked
            return [acceptedEntry("gimbal.turn", [axis, Double(turn.step)]),
                    refusedEntry("checkpoint.unlock", [], kernelActionCode, steps: 1)]
        case 2:   // align aperture — gimbal lock from Euler controls: gimbal y jumped to ±90°
            return [alignCommand(play), refusedEntry("gimbal.turn", [1, 18], outOfRangeCode, steps: 1)]
        case 3:   // move sightline — negative depth projection: a zoom of factor zero
            guard let first = certifiedActions(number).first else { return [] }
            return [actionEntry(first), refusedEntry("zoom.step", [0], stepCode, steps: 1)]
        default:  // inspect parallax — unreachable target ray: the whole budget spent, then one more turn
            var list: [ScenarioStep] = [acceptedEntry("checkpoint.lock"), acceptedEntry("checkpoint.unlock")]
            for index in 0..<play.level.budget {
                let step: Int = index % 2 == 0 ? turn.step : -turn.step
                list.append(acceptedEntry("gimbal.turn", [axis, Double(step)]))
            }
            let last: Int = play.level.budget % 2 == 0 ? turn.step : -turn.step
            list.append(refusedEntry("gimbal.turn", [axis, Double(last)], budgetCode, steps: 1))
            return list
        }
    }

    /// The acceptance scenarios, one per row: its name, seed and entries (see the file header). Empty when a level
    /// cannot be generated or a row cannot be scripted.
    public static var acceptanceScenarios: [(name: String, seed: UInt64, entries: [ScenarioStep])] {
        var list: [(name: String, seed: UInt64, entries: [ScenarioStep])] = []
        prewarm(acceptanceLevels + playthroughLevels)
        for row in 1...acceptanceRows {
            let rowEntries: [ScenarioStep] = acceptanceEntries(row: row)
            guard !rowEntries.isEmpty else { return [] }
            list.append((acceptanceName(row), seed(forLevel: acceptanceLevel(row)), rowEntries))
        }
        return list
    }

    /// The fixtures: a name, the entries from the opening state and the outcome expected after them (nil: none).
    public static var fixtures: [(name: String, entries: [ScenarioStep], outcome: String?)] {
        [("fixture-level-1-solved", completionEntries, wonCode),
         ("fixture-commit-fails", commitFailsEntries, failedCode),
         ("fixture-undo-redo", undoRedoEntries, nil)]
    }

    /// The core prepared with `seed` after playing `entries` as the engine plays them: each entry's steps, then its
    /// action (an action the engine would refuse for its count or range is refused here too and changes nothing);
    /// nil when the seed's level cannot be generated.
    public static func played(seed: UInt64, entries: [ScenarioStep]) -> StarlightSurveyorsExperienceCore? {
        guard var core = try? opening(number: levelNumber(forSeed: seed)) else { return nil }
        var step: Int = 0
        for entry in entries {
            for _ in 0..<max(0, entry.steps) {
                core.update(step: step)
                step += 1
            }
            guard let action = entry.action else { continue }
            if ExperienceInput.validate(control: action.control, values: action.values, controls: controls) != nil {
                continue
            }
            var next: StarlightSurveyorsExperienceCore = core
            if next.apply(ExperienceAction(control: action.control, values: action.values, step: step)).isAccepted {
                core = next
            }
        }
        return core
    }

    /// The digest of the core prepared with `seed` after `entries`, computed as the engine computes it; nil when the
    /// level cannot be generated or the digest cannot be written.
    public static func expectedDigest(for id: ExperienceID, seed: UInt64, entries: [ScenarioStep]) -> String? {
        guard let core = played(seed: seed, entries: entries) else { return nil }
        var builder: DigestBuilder = DigestBuilder(domain: id.rawValue)
        do { try core.writeDigest(into: &builder) } catch { return nil }
        return builder.finish().hex
    }

    /// The scenario manifest of the experience `id`: a round-two game (see the file header).
    public static func manifest(for id: ExperienceID, seed: UInt64 = manifestSeed) -> ScenarioManifest {
        let input: [ScenarioStep] = inputEntries
        let initial: String? = expectedDigest(for: id, seed: seed, entries: [])
        let final: String? = expectedDigest(for: id, seed: seed, entries: input)
        let playthrough: [ScenarioStep] = playthroughEntries
        let hero: [ScenarioStep] = heroEntries
        var specs: [ScenarioSpec] = [
            ScenarioSpec(name: "launch-first-frame", seed: seed, entries: [],
                         expect: ScenarioExpectations(initialDigest: initial)),
            ScenarioSpec(name: "input-response", seed: seed, entries: input,
                         expect: ScenarioExpectations(initialDigest: initial, finalDigest: final)),
            ScenarioSpec(name: "completion", seed: seed, entries: completionEntries,
                         expect: ScenarioExpectations(outcome: wonCode)),
            ScenarioSpec(name: "rejection", seed: seed, entries: rejectionEntries,
                         expect: ScenarioExpectations(initialDigest: initial, finalDigest: initial)),
            ScenarioSpec(name: "save-restore", seed: seed, entries: input,
                         expect: ScenarioExpectations(initialDigest: initial, finalDigest: final)),
            ScenarioSpec(name: "reset", seed: seed, entries: input,
                         expect: ScenarioExpectations(initialDigest: initial, resetDigest: true)),
            ScenarioSpec(name: "suspend-resume", seed: seed, entries: []),
            ScenarioSpec(name: "teardown-reentry", seed: seed, entries: [], cycles: 5),
            ScenarioSpec(name: "cancel-prepare", seed: seed, entries: []),
            ScenarioSpec(name: "full-playthrough", seed: seed, entries: playthrough,
                         expect: ScenarioExpectations(initialDigest: initial,
                                                      finalDigest: expectedDigest(for: id, seed: seed,
                                                                                  entries: playthrough),
                                                      outcome: wonCode)),
            ScenarioSpec(name: "hero", seed: seed, entries: hero,
                         expect: ScenarioExpectations(initialDigest: initial,
                                                      finalDigest: expectedDigest(for: id, seed: seed,
                                                                                  entries: hero),
                                                      outcome: wonCode)),
        ]
        for acceptance in acceptanceScenarios {
            let end: StarlightSurveyorsExperienceCore? = played(seed: acceptance.seed, entries: acceptance.entries)
            specs.append(ScenarioSpec(name: acceptance.name, seed: acceptance.seed, entries: acceptance.entries,
                                      expect: ScenarioExpectations(
                                          initialDigest: expectedDigest(for: id, seed: acceptance.seed, entries: []),
                                          finalDigest: expectedDigest(for: id, seed: acceptance.seed,
                                                                      entries: acceptance.entries),
                                          outcome: end?.outcome?.code)))
        }
        for fixture in fixtures {
            specs.append(ScenarioSpec(name: fixture.name, seed: seed, entries: fixture.entries,
                                      expect: ScenarioExpectations(initialDigest: initial,
                                                                   finalDigest: expectedDigest(
                                                                       for: id, seed: seed, entries: fixture.entries),
                                                                   outcome: fixture.outcome)))
        }
        return ScenarioManifest(experience: id, kind: .game, round: manifestRound, scenarios: specs)
    }
}
#endif
