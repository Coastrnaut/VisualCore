// CrystalQuarryScenarios — feature 533 (R02-G24-03) T-R02G2403-002 (FR-R02G2403-005, 008; SC-R02G2403-004;
// clarification Q4; research R16). The scenarios the verification runner plays for Crystal Quarry, a round-two game,
// all short (owner rule of 2026-11-13), on the pattern of Erosion Painter's (feature 523):
//   - the nine standard scenarios and the two a game needs (`full-playthrough`, `hero`), prepared with seed 0, which
//     opens certified level 1 (`seed % 100 + 1`);
//   - the 80 acceptance scenarios `acceptance-001` … `acceptance-080`, one per row R2-G24-QA-001 … 080 of the archived
//     acceptance matrix (docs/archive/planning/rounds/round2.md, section 6.24.19), each with the seed of its level; the
//     row's archived title (area and condition, verbatim) is ``acceptanceTitle(_:)``;
//   - three fixtures: `fixture-level-1-solved` (the certified plan of level 1 and the commit, outcome `won`),
//     `fixture-commit-fails` (the commit of the level's start plan, outcome `failed`: a certified level's start plan
//     is never won, so it fails `buried`) and `fixture-undo-redo` (the probe move, its undo and its redo).
// Every certified action comes from the generated level's minimal plan (`CrystalQuarryGeneratedLevel.solution.actions`
// without its commit, equal to the stored witness `docs/games/crystal-quarry/levels/NNN.witness.json` without its
// commit — level 1: a split at (2, 0) and a lift at (2, 0)), so a regenerated catalog cannot leave a stale script; the
// plan is won by its actions followed by `quarry.commit`. A `select(plane)` of the plan is issued as `plane.select`
// with the plane's index in the level's ascending planes. A planning action never ends the play (only the commit
// does). The probe move is the plan's first action, else the first legal move in the rules' move order
// (`CrystalQuarryPuzzle.moves`: splits plane by plane, pieces by name, then lifts; a split on a plane other than the
// selected one stands for its `plane.select` and its `cell.split`); the second move is the plan's second action, else
// the first legal lift after the probe. The two input actions are the probe and the second move; input-response,
// save-restore and reset play both and undo the second; completion plays the certified plan of level 1 and the commit
// and expects `won`; full-playthrough wins levels 1, 2 and 3 with `level.next` between them; hero plays the certified
// plan of level 1 and the commit (won, every target exposed, drawn at f = 1); rejection refuses values outside the
// declared ranges, fractional values, actions the kernel refuses (the selected plane again, a split or lift just off
// the lattice or on bedrock, an unsplit with nothing to take back, an unlift of a piece not lifted, an undo or redo
// with nothing to revert), plane indices at or above the level's plane count (`r02-g24.plane`) and wrong value counts
// (never an undeclared control: the content audit forbids one in a manifest).
//
// The acceptance rows name level (7 × (r − 1) + 79) mod 100 + 1 for rows 1 … 10 (080, 087, … 036, 043); the same
// formula gives rows 11 … 80 their level, so the 80 rows visit 80 distinct levels (7 is prime to 100), each opened with
// seed `level − 1`. The rows come in eight families of ten (the matrix's areas, used for the titles); every row plays
// the matrix's legal command by (r − 1) mod 5 and then its paired illegal condition, as the matrix pairs them:
//   0  commit path — the certified plan and `quarry.commit` (won), then gem clipped away — a `cell.lift` of the first
//      node's cell after the level ended, refused `r02-g24.stage`;
//   1  select fracture seam — `plane.select [1]`, then inconsistent chunk identity — `cell.split [12, 0]`, refused
//      `action.out-of-range`;
//   2  rotate cleavage — `plane.rotate` when the level's set has more than one direction, else `plane.select [1]`, then
//      non-manifold shard — `plan.unsplit` with no split, refused `r02-g24.action`;
//   3  split chunk — the certified plan's first split (its `plane.select` when needed and its `cell.split`), else the
//      first legal split at the opening in the rules' move order (16 catalog levels' minimal plans are lifts only),
//      then small chunk explosion — the same `cell.split` repeated, refused `r02-g24.action`;
//   4  expose gem — the certified plan up to and including its first lift, then occluded seam — the same `cell.lift`
//      repeated, refused `r02-g24.action`.
// Feature 535 (R02-G24-05) T-R02G2405-004 (clarifications Q4, Q5): the digests are now schema 2's ("…v2": level, play,
// progress and mode), and `level.next` moves to the next open level, which full-playthrough's campaign wins open before
// each `level.next` (``moveOnEntries(_:)``); `nextLevel(after:)` no longer wraps (nil after level 100), and a script
// that moves on from level 100 sees `level.next` refused `r02-g24.locked` and chooses level 1 with `level.select [1]`;
// a script that moves past a level first wins its certified plan and the commit (an unwon level opens nothing; no
// acceptance row moves past its level today). Rejection also refuses the progression controls' values: wrong value
// counts (`level.select`, `mode.daily`, `mode.practice`, `mode.campaign`, `tutorial.dismiss`), values outside the
// declared ranges (level 0 and 101; year 0, month 13, day 32), fractional values (`r02-g24.not-whole`), a locked level
// and `level.next` from the fresh level 1 (`r02-g24.locked`) and impossible dates (`r02-g24.date`). The manifest is
// regenerated by the lead (`UPDATE_SCENARIO_MANIFEST=1`).
// Feature 537 (R02-G24-07) T-R02G2407-003: digests are schema 3's ("…v3": the progress with its traces), wins store
// their traces, and rejection also refuses the replay and sound controls' wrong value counts (`replay.start`,
// `replay.step`, `replay.stop`, `settings.sound`); the manifest is regenerated by the lead
// (`UPDATE_SCENARIO_MANIFEST=1`).
// The expected digests and outcomes are derived by playing the entries on a core exactly as the engine plays them; the
// tests replay every scenario through `ExperienceEngine`. No clock, no random source.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import VisualCoreExperience

extension CrystalQuarryExperienceCore {
    /// The seed of every standard scenario: it opens certified level 1.
    public static let manifestSeed: UInt64 = 0
    /// The round of the game in the scenario manifest.
    public static let manifestRound = 2
    /// The levels `full-playthrough` wins in order, with `level.next` between them (each campaign win opens the next
    /// level, so `level.next` reaches it; feature 535).
    public static let playthroughLevels: [Int] = [1, 2, 3]
    /// The number of acceptance rows (R2-G24-QA-001 … 080).
    public static let acceptanceRows = 80
    /// The rows of one acceptance family (the matrix's areas come in blocks of ten).
    public static let acceptanceFamilySize = 10
    /// The archived matrix's eight areas, in row order (round2.md section 6.24.19, verbatim).
    public static let acceptanceAreas: [String] = [
        "Truth and state transitions", "Solver witness and rejection", "Numeric and geometry edge",
        "Touch and camera semantics", "Rendering and shaders", "Accessibility and safety", "Persistence and replay",
        "Integration, privacy and devices",
    ]
    /// The archived matrix's ten conditions, by (row − 1) mod 10 (round2.md section 6.24.19, verbatim).
    public static let acceptanceConditions: [String] = [
        "fresh install and zero-history start", "mid-level save/resume", "boundary minimum control",
        "boundary maximum control", "repeated rapid input", "input interrupted by app background",
        "language and larger text layout", "high-contrast/reduce-motion enabled", "all puzzle controls exercised",
        "resume after an app process kill",
    ]
    /// The matrix's five legal commands, by (row − 1) mod 5 (round2.md section 6.24.19, verbatim).
    public static let acceptanceCommands: [String] = [
        "commit path", "select fracture seam", "rotate cleavage", "split chunk", "expose gem",
    ]
    /// The matrix's five illegal conditions, paired with the commands by (row − 1) mod 5 (verbatim).
    public static let acceptanceIllegal: [String] = [
        "gem clipped away", "inconsistent chunk identity", "non-manifold shard", "small chunk explosion",
        "occluded seam",
    ]

    /// The result code of an accepted action.
    static let acceptedCode = "accepted"
    /// The engine's code for a value outside its declared range.
    static let outOfRangeCode = "action.out-of-range"
    /// The engine's code for a wrong number of values.
    static let wrongCountCode = "action.wrong-value-count"
    /// The code of a fractional column, row or plane index.
    static let notWholeCode = "action.rule." + CrystalQuarryExperienceRule.notWhole
    /// The code of a plane index at or above the level's plane count within the declared range (`plane.select`).
    static let planeCode = "action.rule." + CrystalQuarryExperienceRule.plane
    /// The code of the kernel's action refusal (the selected plane again, rotate with one direction, a split or lift
    /// off the lattice, on bedrock or a lifted piece, a repeated split or one with an empty side, nothing to unsplit,
    /// an unlift of a piece not lifted, nothing to undo or redo).
    static let kernelActionCode = "action.rule." + CrystalQuarryError.action("").reasonCode
    /// The code of the kernel's stage refusal (a planning action or commit outside stage `playing`, an undo of a won
    /// play).
    static let stageCode = "action.rule." + CrystalQuarryError.stage.reasonCode
    /// The code of the kernel's budget refusal (a split or lift with no action left).
    static let budgetCode = "action.rule." + CrystalQuarryError.budget.reasonCode
    /// The code of the adapter's locked refusal (a level not yet open, no next open level; never a payment gate;
    /// feature 535).
    static let lockedCode = "action.rule." + CrystalQuarryExperienceRule.locked
    /// The code of the adapter's impossible-date refusal (`mode.daily`, feature 535).
    static let dateCode = "action.rule." + CrystalQuarryExperienceRule.date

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

    /// The values of `cell`: its column and row.
    static func values(_ cell: CrystalQuarryCell) -> [Double] {
        [Double(cell.column), Double(cell.row)]
    }

    /// The index of `plane` in `level`'s ascending planes (0 when the level lacks it, which no certified action does).
    static func planeIndex(_ plane: CrystalQuarryPlane, in level: CrystalQuarryLevel) -> Int {
        level.planes.firstIndex(of: plane) ?? 0
    }

    /// The control and values that issue a kernel action in `level`.
    static func scripted(_ action: CrystalQuarryAction, in level: CrystalQuarryLevel) -> ScriptedAction {
        switch action {
        case .select(let plane): ScriptedAction("plane.select", [Double(planeIndex(plane, in: level))])
        case .rotate: ScriptedAction("plane.rotate", [])
        case .split(let cell): ScriptedAction("cell.split", values(cell))
        case .unsplit: ScriptedAction("plan.unsplit", [])
        case .lift(let cell): ScriptedAction("cell.lift", values(cell))
        case .unlift(let cell): ScriptedAction("cell.unlift", values(cell))
        case .commit: ScriptedAction("quarry.commit", [])
        }
    }

    /// The accepted entry of a kernel action in `level`.
    static func actionEntry(_ action: CrystalQuarryAction, in level: CrystalQuarryLevel, steps: Int = 1)
        -> ScenarioStep {
        ScenarioStep(steps: steps, action: scripted(action, in: level), result: acceptedCode)
    }

    /// The refused entry of a kernel action in `level`, expecting `result`.
    static func refusedAction(_ action: CrystalQuarryAction, in level: CrystalQuarryLevel, _ result: String)
        -> ScenarioStep {
        ScenarioStep(steps: 1, action: scripted(action, in: level), result: result)
    }

    /// The accepted entry of the commit.
    static func commitEntry() -> ScenarioStep { acceptedEntry("quarry.commit") }

    /// The certified level and plan of manifest number `number`; nil when it cannot be generated.
    static func certified(_ number: Int) -> CrystalQuarryGeneratedLevel? {
        try? generated(number: number)
    }

    /// The certified plan's actions of manifest number `number` (the commit not included); empty when the level cannot
    /// be generated.
    public static func certifiedActions(_ number: Int) -> [CrystalQuarryAction] {
        guard let solution = certified(number)?.solution else { return [] }
        var actions: [CrystalQuarryAction] = []
        for action in solution.actions where action != .commit { actions.append(action) }
        return actions
    }

    /// The entries of `actions` in manifest number `number`'s level; empty when the level cannot be generated.
    static func entries(_ actions: [CrystalQuarryAction], number: Int) -> [ScenarioStep] {
        guard let level = certified(number)?.level else { return [] }
        var list: [ScenarioStep] = []
        for action in actions { list.append(actionEntry(action, in: level)) }
        return list
    }

    /// The entries that win manifest number `number`: its certified actions, then the commit; empty when the level
    /// cannot be generated.
    public static func winningEntries(_ number: Int) -> [ScenarioStep] {
        guard certified(number) != nil else { return [] }
        return entries(certifiedActions(number), number: number) + [commitEntry()]
    }

    /// Certifies the levels of `numbers` concurrently into the process cache (certification is pure and
    /// deterministic), so building the manifest's 80 acceptance scenarios stays short.
    static func prewarm(_ numbers: [Int]) {
        DispatchQueue.concurrentPerform(iterations: numbers.count) { index in
            _ = try? generated(number: numbers[index])
        }
    }

    /// The opening play of manifest number `number` (begun, past its tutorial); nil when it cannot be generated.
    static func openingPlay(_ number: Int) -> CrystalQuarryPlay? {
        guard let level = certified(number)?.level else { return nil }
        return try? freshPlay(of: level)
    }

    /// The legal moves of `play` in the rules' order (`CrystalQuarryPuzzle.moves`); empty outside stage `playing` or
    /// with the budget spent.
    static func legalMoves(_ play: CrystalQuarryPlay) -> [CrystalQuarryMove] {
        guard play.stage == .playing else { return [] }
        let position = CrystalQuarryPuzzle.Position(plan: play.plan, actionsSpent: play.actionsSpent)
        return CrystalQuarryPuzzle(level: play.level).moves(in: position)
    }

    /// The play actions of `move` from `play`: a split on a plane other than the selected one is its `select` and its
    /// `split`; otherwise the one action.
    static func actions(of move: CrystalQuarryMove, from play: CrystalQuarryPlay) -> [CrystalQuarryAction] {
        switch move {
        case .split(let cell, let plane):
            return plane == play.selected ? [.split(cell)] : [.select(plane), .split(cell)]
        case .lift(let cell):
            return [.lift(cell)]
        }
    }

    /// `play` after `action`, applied with its current fingerprint; nil when the kernel refuses it.
    static func after(_ play: CrystalQuarryPlay, _ action: CrystalQuarryAction) -> CrystalQuarryPlay? {
        var next: CrystalQuarryPlay = play
        guard (try? next.apply(action, expecting: next.fingerprint)) != nil else { return nil }
        return next
    }

    /// `play` after `actions` in order; nil when the kernel refuses one.
    static func after(_ play: CrystalQuarryPlay, _ actions: [CrystalQuarryAction]) -> CrystalQuarryPlay? {
        var current: CrystalQuarryPlay = play
        for action in actions {
            guard let next = after(current, action) else { return nil }
            current = next
        }
        return current
    }

    /// The probe move of manifest number `number`: the certified plan's first action, else the first legal move at the
    /// opening (one or two actions); empty when there is none.
    public static func probeMove(_ number: Int) -> [CrystalQuarryAction] {
        guard let play = openingPlay(number) else { return [] }
        var candidates: [[CrystalQuarryAction]] = []
        if let first = certifiedActions(number).first { candidates.append([first]) }
        for move in legalMoves(play) { candidates.append(actions(of: move, from: play)) }
        for candidate in candidates where after(play, candidate)?.stage == .playing {
            return candidate
        }
        return []
    }

    /// The second move of manifest number `number`: the certified plan's second action when the probe is its first,
    /// else the first legal lift after the probe; nil when there is none.
    public static func secondMove(_ number: Int) -> CrystalQuarryAction? {
        let probe: [CrystalQuarryAction] = probeMove(number)
        guard let play = openingPlay(number), !probe.isEmpty, let moved = after(play, probe) else { return nil }
        let plan: [CrystalQuarryAction] = certifiedActions(number)
        var candidates: [CrystalQuarryAction] = []
        if plan.count >= 2 && [plan[0]] == probe { candidates.append(plan[1]) }
        for move in legalMoves(moved) {
            if case .lift(let cell) = move { candidates.append(.lift(cell)) }
        }
        for candidate in candidates where after(moved, candidate)?.stage == .playing {
            return candidate
        }
        return nil
    }

    /// The input actions on the opening level: the probe move, then the second move; empty when there is none.
    public static var inputActions: [CrystalQuarryAction] {
        let number: Int = levelNumber(forSeed: manifestSeed)
        let probe: [CrystalQuarryAction] = probeMove(number)
        guard !probe.isEmpty, let second = secondMove(number) else { return [] }
        return probe + [second]
    }

    /// The actions of input-response, save-restore and reset: the ``inputActions``, then the last undone.
    public static var inputEntries: [ScenarioStep] {
        let number: Int = levelNumber(forSeed: manifestSeed)
        let actions: [CrystalQuarryAction] = inputActions
        guard !actions.isEmpty, let level = certified(number)?.level else { return [] }
        var list: [ScenarioStep] = []
        for action in actions { list.append(actionEntry(action, in: level, steps: 10)) }
        list.append(acceptedEntry("play.undo", steps: 10))
        return list
    }

    /// The entries of completion: the certified plan of the opening level and the commit.
    public static var completionEntries: [ScenarioStep] {
        winningEntries(levelNumber(forSeed: manifestSeed))
    }

    /// The entries of full-playthrough: the certified plans of ``playthroughLevels``, each with its commit, with
    /// `level.next` between them.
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

    /// The entries of hero: the certified plan of the opening level and the commit (won, every target exposed; the
    /// frame checks draw it settled at f = 1).
    public static var heroEntries: [ScenarioStep] {
        winningEntries(levelNumber(forSeed: manifestSeed))
    }

    /// The entries of `fixture-commit-fails`: the commit of level 1's start plan (it fails `buried`).
    public static var commitFailsEntries: [ScenarioStep] {
        guard certified(levelNumber(forSeed: manifestSeed)) != nil else { return [] }
        return [commitEntry()]
    }

    /// The entries of `fixture-undo-redo`: the probe move, its undo and its redo (a two-action probe is undone and
    /// redone action by action).
    public static var undoRedoEntries: [ScenarioStep] {
        let number: Int = levelNumber(forSeed: manifestSeed)
        let probe: [CrystalQuarryAction] = probeMove(number)
        guard !probe.isEmpty else { return [] }
        var list: [ScenarioStep] = entries(probe, number: number)
        for _ in probe { list.append(acceptedEntry("play.undo")) }
        for _ in probe { list.append(acceptedEntry("play.redo")) }
        return list
    }

    /// The first bedrock cell of `level` (ascending row, column); nil when it has no bedrock.
    static func bedrockCell(_ level: CrystalQuarryLevel) -> CrystalQuarryCell? {
        let chunks: [[Int]] = CrystalQuarryRock.chunks(level)
        for row in 0..<level.height {
            for column in 0..<level.width where level.isBedrock(chunk: chunks[row][column]) {
                return CrystalQuarryCell(column: column, row: row)
            }
        }
        return nil
    }

    /// A cell just off `level`'s lattice within the declared ranges: column W at row 0, or row H at column 0 for a
    /// lattice 12 wide; nil when the lattice fills both ranges.
    static func offLattice(_ level: CrystalQuarryLevel) -> CrystalQuarryCell? {
        if level.width <= columnRange.upperBound { return CrystalQuarryCell(column: level.width, row: 0) }
        if level.height <= rowRange.upperBound { return CrystalQuarryCell(column: 0, row: level.height) }
        return nil
    }

    /// The entries of rejection, from the opening state of level 1 (see the file header).
    public static var rejectionEntries: [ScenarioStep] {
        let number: Int = levelNumber(forSeed: manifestSeed)
        guard let play = openingPlay(number) else { return [] }
        let level: CrystalQuarryLevel = play.level
        let highColumn: Double = Double(columnRange.upperBound + 1)
        let highRow: Double = Double(rowRange.upperBound + 1)
        let highPlane: Double = Double(planeRange.upperBound + 1)
        let firstNode: [Double] = values(level.nodes[0].cell)
        var list: [ScenarioStep] = [
            refusedEntry("cell.split", [highColumn, 0], outOfRangeCode),
            refusedEntry("cell.split", [-1, 0], outOfRangeCode),
            refusedEntry("cell.split", [0, highRow], outOfRangeCode),
            refusedEntry("cell.split", [0, -1], outOfRangeCode),
            refusedEntry("cell.lift", [highColumn, 0], outOfRangeCode),
            refusedEntry("cell.lift", [0, -1], outOfRangeCode),
            refusedEntry("cell.unlift", [0, highRow], outOfRangeCode),
            refusedEntry("cell.unlift", [-1, 0], outOfRangeCode),
            refusedEntry("plane.select", [highPlane], outOfRangeCode),
            refusedEntry("plane.select", [-1], outOfRangeCode),
            refusedEntry("cell.split", [0.5, 0], notWholeCode),
            refusedEntry("cell.split", [0, 0.5], notWholeCode),
            refusedEntry("cell.lift", [1.5, 1], notWholeCode),
            refusedEntry("cell.unlift", [0, 2.5], notWholeCode),
            refusedEntry("plane.select", [0.5], notWholeCode),
            refusedEntry("plane.select", [0], kernelActionCode),
            refusedEntry("plan.unsplit", [], kernelActionCode),
            refusedEntry("cell.unlift", firstNode, kernelActionCode),
            refusedEntry("play.undo", [], kernelActionCode),
            refusedEntry("play.redo", [], kernelActionCode),
        ]
        if let off = offLattice(level) {
            list.append(refusedEntry("cell.split", values(off), kernelActionCode))
            list.append(refusedEntry("cell.lift", values(off), kernelActionCode))
            list.append(refusedEntry("cell.unlift", values(off), kernelActionCode))
        }
        if let bedrock = bedrockCell(level) {
            list.append(refusedEntry("cell.split", values(bedrock), kernelActionCode))
            list.append(refusedEntry("cell.lift", values(bedrock), kernelActionCode))
        }
        if level.planes.count <= planeRange.upperBound {
            list.append(refusedEntry("plane.select", [Double(level.planes.count)], planeCode))
            list.append(refusedEntry("plane.select", [Double(planeRange.upperBound)], planeCode))
        }
        list += [
            refusedEntry("cell.split", [], wrongCountCode),
            refusedEntry("cell.split", [0], wrongCountCode),
            refusedEntry("cell.split", [0, 0, 0], wrongCountCode),
            refusedEntry("cell.lift", [0], wrongCountCode),
            refusedEntry("cell.lift", [0, 0, 0], wrongCountCode),
            refusedEntry("cell.unlift", [], wrongCountCode),
            refusedEntry("plane.select", [], wrongCountCode),
            refusedEntry("plane.select", [1, 1], wrongCountCode),
            refusedEntry("plane.rotate", [1], wrongCountCode),
            refusedEntry("plan.unsplit", [1], wrongCountCode),
            refusedEntry("quarry.commit", [1], wrongCountCode),
            refusedEntry("play.undo", [1], wrongCountCode),
            refusedEntry("play.redo", [1], wrongCountCode),
            refusedEntry("level.next", [1], wrongCountCode),
            // Feature 535: the progression controls.
            refusedEntry("level.select", [], wrongCountCode),
            refusedEntry("level.select", [1, 1], wrongCountCode),
            refusedEntry("mode.daily", [2026, 1], wrongCountCode),
            refusedEntry("mode.daily", [2026, 1, 1, 1], wrongCountCode),
            refusedEntry("mode.practice", [1], wrongCountCode),
            refusedEntry("mode.campaign", [1], wrongCountCode),
            refusedEntry("tutorial.dismiss", [1], wrongCountCode),
            // Feature 537: the replay and sound controls.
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

    /// The level of acceptance row `row` (1 … 80): (7 × (row − 1) + 79) mod 100 + 1, the levels the archived rows
    /// 1 … 10 name (080, 087, … 036, 043), continued for rows 11 … 80.
    public static func acceptanceLevel(_ row: Int) -> Int { (7 * (row - 1) + 79) % 100 + 1 }

    /// The level of each acceptance row, in row order: 80 distinct levels.
    public static var acceptanceLevels: [Int] {
        var levels: [Int] = []
        for row in 1...acceptanceRows { levels.append(acceptanceLevel(row)) }
        return levels
    }

    /// `number` written with at least three digits.
    static func threeDigits(_ number: Int) -> String {
        let digits = String(number)
        return String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// The scenario name of acceptance row `row` (1 … 80): `acceptance-001` … `acceptance-080` (the validator counts
    /// the `acceptance-` prefix; names are lower case, so the archived title is ``acceptanceTitle(_:)``).
    public static func acceptanceName(_ row: Int) -> String { "acceptance-" + threeDigits(row) }

    /// The archived matrix id of acceptance row `row` (1 … 80): `R2-G24-QA-001` … `R2-G24-QA-080`.
    public static func acceptanceRowID(_ row: Int) -> String { "R2-G24-QA-" + threeDigits(row) }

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
    /// the win opened; nil after level 100 (no wrap since feature 535: `level.next` from 100 is refused
    /// `r02-g24.locked`).
    public static func nextLevel(after number: Int) -> Int? {
        number < levelNumbers.upperBound ? number + 1 : nil
    }

    /// The entries that move a script from its won campaign play of level `number` on: `level.next` to
    /// ``nextLevel(after:)``; from level 100, whose `level.next` is refused ``lockedCode``, that refusal and then
    /// level 1 chosen with `level.select [1]` (feature 535). The caller first wins `number`'s certified plan and the
    /// commit.
    public static func moveOnEntries(_ number: Int) -> [ScenarioStep] {
        guard nextLevel(after: number) == nil else { return [acceptedEntry("level.next")] }
        return [refusedEntry("level.next", [], lockedCode, steps: 1),
                acceptedEntry("level.select", [Double(levelNumbers.lowerBound)])]
    }

    /// Whether `level`'s cleavage set has more than one direction (so `plane.rotate` is accepted).
    static func hasSeveralDirections(_ level: CrystalQuarryLevel) -> Bool {
        var directions: Set<CrystalQuarryCleavage> = []
        for plane in level.planes { directions.insert(plane.direction) }
        return directions.count > 1
    }

    /// The split chunk command of manifest number `number`: the certified plan up to and including its first split
    /// (its `select` and any earlier action included) when it has one, else the first legal split at the opening (its
    /// `select` when needed); empty when there is none.
    public static func splitCommand(_ number: Int) -> [CrystalQuarryAction] {
        let plan: [CrystalQuarryAction] = certifiedActions(number)
        for index in plan.indices {
            if case .split = plan[index] { return Array(plan[...index]) }
        }
        guard let play = openingPlay(number) else { return [] }
        for move in legalMoves(play) {
            if case .split = move { return actions(of: move, from: play) }
        }
        return []
    }

    /// The expose gem command of manifest number `number`: the certified plan up to and including its first lift;
    /// empty when the plan has no lift.
    public static func liftCommand(_ number: Int) -> [CrystalQuarryAction] {
        let plan: [CrystalQuarryAction] = certifiedActions(number)
        for index in plan.indices {
            if case .lift = plan[index] { return Array(plan[...index]) }
        }
        return []
    }

    /// The entries of acceptance row `row` (1 … 80) on its level (see the file header); empty when the level cannot be
    /// generated or the row cannot be scripted.
    public static func acceptanceEntries(row: Int) -> [ScenarioStep] {
        let number: Int = acceptanceLevel(row)
        guard let level = certified(number)?.level else { return [] }
        switch acceptanceCommand(row) {
        case 0:   // commit path — gem clipped away: a lift after the level ended
            let winning: [ScenarioStep] = winningEntries(number)
            return winning + [refusedEntry("cell.lift", values(level.nodes[0].cell), stageCode, steps: 1)]
        case 1:   // select fracture seam — inconsistent chunk identity: a split at column 12
            return [acceptedEntry("plane.select", [1]),
                    refusedEntry("cell.split", [Double(columnRange.upperBound + 1), 0], outOfRangeCode, steps: 1)]
        case 2:   // rotate cleavage — non-manifold shard: an unsplit with no split
            let rotate: ScenarioStep = hasSeveralDirections(level)
                ? acceptedEntry("plane.rotate") : acceptedEntry("plane.select", [1])
            return [rotate, refusedEntry("plan.unsplit", [], kernelActionCode, steps: 1)]
        case 3:   // split chunk — small chunk explosion: the same split repeated
            let command: [CrystalQuarryAction] = splitCommand(number)
            guard let split = command.last else { return [] }
            return entries(command, number: number) + [refusedAction(split, in: level, kernelActionCode)]
        default:  // expose gem — occluded seam: the same lift repeated
            let command: [CrystalQuarryAction] = liftCommand(number)
            guard let lift = command.last else { return [] }
            return entries(command, number: number) + [refusedAction(lift, in: level, kernelActionCode)]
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
    public static func played(seed: UInt64, entries: [ScenarioStep]) -> CrystalQuarryExperienceCore? {
        guard var core = try? opening(number: levelNumber(forSeed: seed)) else { return nil }
        var step = 0
        for entry in entries {
            for _ in 0..<max(0, entry.steps) {
                core.update(step: step)
                step += 1
            }
            guard let action = entry.action else { continue }
            if ExperienceInput.validate(control: action.control, values: action.values, controls: controls) != nil {
                continue
            }
            var next = core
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
        var builder = DigestBuilder(domain: id.rawValue)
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
            let end: CrystalQuarryExperienceCore? = played(seed: acceptance.seed, entries: acceptance.entries)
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
