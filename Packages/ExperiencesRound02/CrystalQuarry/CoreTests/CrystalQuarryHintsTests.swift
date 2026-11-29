// CrystalQuarryHintsTests — feature 535 (R02-G24-05) T-R02G2405-002 (FR-R02G2405-002, 003, 008, 009, 010;
// SC-R02G2405-002, 003; clarifications Q1, Q3; research R1 … R3). Hints and failure explanations of Crystal Quarry. The
// 100 certified levels and their certified plans are read from the stored witnesses
// (docs/games/crystal-quarry/levels/NNN.witness.json: the level's stored form and the solver's play actions — selects,
// splits and lifts, then the commit; byte-identical to the regenerated witnesses by `CrystalQuarryCatalogTests`), once
// per test process; the certified puzzle moves are read off the actions (a split takes the selected plane, the level's
// first plane at the opening), and levels 1 … 3 are compared with `CrystalQuarryExperienceCore.generated(number:)`.
//
// Per band of 20 levels: the hint plan from every opening is the certified witness; the level 1, 2 and 3 texts of the
// first hint match texts written here; following exact (level 3) hints, re-asked after every action, then the hinted
// commit wins spending exactly the witness's planning actions within the budget, the actions followed are the
// witness's action list (selects included), and no hint changes the play. 200 seeded reachable states (seed 2_535
// plus the group, 8 × 25: 0 … 4 random legal actions, selects included, from a random certified opening, sometimes one
// undone) get a hint the kernel accepts (the commit only when the plan already wins; stuck only when an independent
// brute force finds no win within min(actions left, 2)), the hint is the plan's first move (a select of its plane
// first when needed), the plan then the commit wins within the actions left, the work stays within the bound, and no
// hint changes the play. 500 seeded failures (seed 2_535 + 100 plus the quarter, 4 × 125: random legal actions from a
// certified opening, some undone and redone, then the commit, some shown as a result, drawn until the commit fails;
// every fifth failure aimed at one cause in turn by one move — or, failing that, two — from the opening, a witness
// prefix or the certified plan, the levels searched from the quarter's onwards until the cause appears) cover all five
// causes (energy, cleaved, carried, collapse, buried) in every quarter and are explained with their true step, plane,
// piece, seam, node, cost and energy: the failure equals the one judged before the commit, its values agree with the
// report and the level, and the text equals the one written here. Off the witness prefix (the certified plan or an
// opening, each followed by a legal move to a plan that is no prefix plan and does not win), an independent brute
// force over every plan reachable within min(actions left, 2) decides whether a win exists and its shortest length;
// the plan exists exactly then, has that length, wins through the kernel and does not change the play; the search
// equals a reference search on the puzzle contract (same sequence, same work) and a work bound below the plans it
// judges returns nil. Without the certified plan, one and two witness moves short of every certified plan, the search
// finds a win of the brute force's shortest length that wins through the kernel (200 states). Hand cases check the
// stages, the select hint of level 3, the stuck text with no action left, the prefix rule (lifts as a set, the
// selected plane ignored), the hint texts and every failure wording. No clock; deterministic, explicit types, plain
// loops (CI type-check rule); no wall-clock asserts.
import Foundation
import Testing
import VisualCoreSimulation
@testable import CrystalQuarryCore

/// The repository's witness directory, found from this file (five levels up: CoreTests, CrystalQuarry, the package,
/// Packages).
private let hintWitnessDirectory: URL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("docs/games/crystal-quarry/levels", isDirectory: true)

/// The parts of a stored witness these tests use: the manifest number, the level and the play actions.
fileprivate struct HintWitness: Decodable {
    /// The manifest number.
    let number: Int
    /// The certified level (decoded under the level's own rules).
    let level: CrystalQuarryLevel
    /// The solver's play actions: selects, splits and lifts, then `commit`.
    let actions: [CrystalQuarryAction]
}

/// A certified level with its plan's play actions and puzzle moves.
fileprivate struct HintCertified: Sendable {
    /// The manifest number.
    let number: Int
    /// The level.
    let level: CrystalQuarryLevel
    /// The plan's play actions, the closing commit included.
    let actions: [CrystalQuarryAction]
    /// The plan's puzzle moves (splits with their planes, lifts), no select, no commit.
    let moves: [CrystalQuarryMove]
}

/// The puzzle moves of the play actions `actions` on `level`, read here: a select changes the selected plane (the
/// level's first plane at the opening), a split takes the selected plane, a lift is kept, the commit is skipped.
private func movesOf(_ actions: [CrystalQuarryAction], level: CrystalQuarryLevel) -> [CrystalQuarryMove] {
    var selected: CrystalQuarryPlane = level.planes[0]
    var moves: [CrystalQuarryMove] = []
    for action in actions {
        switch action {
        case .select(let plane): selected = plane
        case .split(let cell): moves.append(.split(cell, selected))
        case .lift(let cell): moves.append(.lift(cell))
        case .rotate, .unsplit, .unlift, .commit: break
        }
    }
    return moves
}

/// The certified level `number` read from its stored witness.
private func readCertified(_ number: Int) throws -> HintCertified {
    let name: String = String(format: "%03d.witness.json", number)
    let data: Data = try Data(contentsOf: hintWitnessDirectory.appendingPathComponent(name))
    let witness: HintWitness = try JSONDecoder().decode(HintWitness.self, from: data)
    return HintCertified(number: witness.number, level: witness.level, actions: witness.actions,
                         moves: movesOf(witness.actions, level: witness.level))
}

/// The 100 certified levels in manifest order, read once per process.
private let hintCatalog: Result<[HintCertified], any Error> = Result {
    var result: [HintCertified] = []
    for number in 1...100 { result.append(try readCertified(number)) }
    return result
}

/// The 100 certified levels in manifest order.
private func hintLevels() throws -> [HintCertified] { try hintCatalog.get() }

/// The opening play of `level`: begun, past its tutorial.
private func hintOpening(_ level: CrystalQuarryLevel) throws -> CrystalQuarryPlay {
    var play: CrystalQuarryPlay = CrystalQuarryPlay(level: level)
    try play.handle(.begin)
    if play.stage == .tutorial { try play.handle(.dismissTutorial) }
    return play
}

/// A whole number written here, with a true minus sign for negatives.
private func expectedNumber(_ value: Int) -> String {
    value < 0 ? "\u{2212}" + String(-value) : String(value)
}

/// A cell written here, "(column, row)".
private func expectedCell(_ cell: CrystalQuarryCell) -> String {
    "(" + String(cell.column) + ", " + String(cell.row) + ")"
}

/// A cleavage direction written here.
private func expectedDirection(_ direction: CrystalQuarryCleavage) -> String {
    switch direction {
    case .horizontal: return "horizontal"
    case .vertical: return "vertical"
    case .rising: return "rising"
    case .falling: return "falling"
    }
}

/// A plane written here, "falling plane 3".
private func expectedPlane(_ plane: CrystalQuarryPlane) -> String {
    expectedDirection(plane.direction) + " plane " + expectedNumber(plane.offset)
}

/// The slab part of `cell`, written here: a column below W / 2 is left, a row below H / 2 upper.
private func expectedQuadrant(_ cell: CrystalQuarryCell, level: CrystalQuarryLevel) -> String {
    let upper: Bool = Double(cell.row) < Double(level.height) / 2.0
    let left: Bool = Double(cell.column) < Double(level.width) / 2.0
    return "in the " + (upper ? "upper" : "lower") + " " + (left ? "left" : "right")
}

/// The texts at levels 1, 2 and 3 of the hint for `move` with `selected` the selected plane, written here independently
/// of the hint engine: a select when the move is a split on another plane, else the split or the lift.
private func expectedHintTexts(_ move: CrystalQuarryMove, selected: CrystalQuarryPlane,
                               level: CrystalQuarryLevel) -> [String] {
    switch move {
    case .split(let cell, let plane):
        if plane != selected {
            return ["Choose another cleavage plane", "Choose a " + expectedDirection(plane.direction) + " plane",
                    "Choose " + expectedPlane(plane)]
        }
        return ["Split a piece",
                "Split a piece " + expectedQuadrant(cell, level: level) + " along a "
                    + expectedDirection(plane.direction) + " plane",
                "Split piece " + expectedCell(cell) + " along " + expectedPlane(plane)]
    case .lift(let cell):
        return ["Lift a piece", "Lift a piece " + expectedQuadrant(cell, level: level),
                "Lift piece " + expectedCell(cell)]
    }
}

/// The play action a hint for `move` suggests with `selected` the selected plane, written here.
private func expectedHintAction(_ move: CrystalQuarryMove, selected: CrystalQuarryPlane) -> CrystalQuarryAction {
    switch move {
    case .split(let cell, let plane): return plane != selected ? .select(plane) : .split(cell)
    case .lift(let cell): return .lift(cell)
    }
}

/// The words of node `index`'s kind, written here.
private func expectedGemWords(_ kind: CrystalQuarryNode.Kind) -> String {
    switch kind {
    case .plain: return "gem"
    case .critical: return "critical gem"
    case .target: return "target gem"
    }
}

/// The explanation of `failure` on `level`, written here independently of the explanation and of the level's words.
private func expectedExplanation(_ failure: CrystalQuarryFailure, level: CrystalQuarryLevel) -> String {
    let sentence: String
    switch failure {
    case let .energy(step, plane, piece, cost, energyLeft):
        sentence = "Split " + String(step + 1) + ": " + expectedPlane(plane) + " across piece " + expectedCell(piece)
            + " costs " + expectedNumber(cost) + ", above the " + expectedNumber(energyLeft) + " energy left."
    case let .cleaved(step, seam):
        let joined: CrystalQuarrySeam = level.seams[seam]
        sentence = "Split " + String(step + 1) + " crosses " + (joined.critical ? "critical seam " : "seam ")
            + expectedCell(level.nodes[joined.a].cell) + " to " + expectedCell(level.nodes[joined.b].cell) + "."
    case let .carried(piece, node):
        sentence = "Lifting piece " + expectedCell(piece) + " carries " + expectedGemWords(level.nodes[node].kind)
            + " " + expectedCell(level.nodes[node].cell) + " away."
    case let .collapse(piece):
        sentence = "Piece " + expectedCell(piece) + " unsupported."
    case let .buried(node):
        sentence = "Target " + expectedCell(level.nodes[node].cell) + " buried."
    }
    return sentence + " Undo the last action or retry the level."
}

/// The cause of `failure`: energy, cleaved, carried, collapse or buried.
private func causeName(_ failure: CrystalQuarryFailure) -> String {
    switch failure {
    case .energy: return "energy"
    case .cleaved: return "cleaved"
    case .carried: return "carried"
    case .collapse: return "collapse"
    case .buried: return "buried"
    }
}

/// The problems of `failure` against the report of the plan it was judged on and the level (empty: every value is
/// true): the step, plane, piece, cost and energy left of an energy failure are the report's step; a cleaved seam is
/// critical and crossed by its step; a carried node is critical and lies in the lifted piece; a collapsed piece remains
/// and is not supported; a buried node is a target not exposed.
private func untrueValues(_ failure: CrystalQuarryFailure, report: CrystalQuarryReport,
                          level: CrystalQuarryLevel) -> [String] {
    var problems: [String] = []
    switch failure {
    case let .energy(step, plane, piece, cost, energyLeft):
        guard step >= 0 && step < report.steps.count else { return ["energy step \(step)"] }
        let judged: CrystalQuarryStep = report.steps[step]
        if judged.split.plane != plane { problems.append("energy plane") }
        if judged.split.piece != piece { problems.append("energy piece") }
        if judged.cost != cost { problems.append("energy cost \(cost) of \(judged.cost)") }
        if judged.energyBefore != energyLeft { problems.append("energy left \(energyLeft)") }
        if cost <= energyLeft { problems.append("energy cost within the energy left") }
        var before: Int = level.energy
        for index in 0..<step { before -= report.steps[index].cost }
        if before != energyLeft { problems.append("energy left not the level's energy less the earlier costs") }
    case let .cleaved(step, seam):
        guard step >= 0 && step < report.steps.count else { return ["cleaved step \(step)"] }
        guard seam >= 0 && seam < level.seams.count else { return ["cleaved seam \(seam)"] }
        if !level.seams[seam].critical { problems.append("cleaved seam not critical") }
        if !report.steps[step].crossedSeams.contains(seam) { problems.append("cleaved seam not crossed") }
    case let .carried(piece, node):
        guard node >= 0 && node < level.nodes.count else { return ["carried node \(node)"] }
        let cell: CrystalQuarryCell = level.nodes[node].cell
        if !level.nodes[node].isCritical { problems.append("carried node not critical") }
        if !report.lifted.contains(piece) { problems.append("carried piece not lifted") }
        if report.pieces[cell.row][cell.column] != piece { problems.append("carried node not in the piece") }
    case let .collapse(piece):
        if !report.pieceNames.contains(piece) { problems.append("collapse piece unknown") }
        if report.lifted.contains(piece) { problems.append("collapse piece lifted") }
        if report.supported.contains(piece) { problems.append("collapse piece supported") }
    case let .buried(node):
        guard node >= 0 && node < level.nodes.count else { return ["buried node \(node)"] }
        if level.nodes[node].kind != .target { problems.append("buried node not a target") }
        if report.exposedNodes.contains(node) { problems.append("buried node exposed") }
    }
    return problems
}

/// The legal moves of `play` (the puzzle contract's, in its order).
private func legalMoves(_ play: CrystalQuarryPlay) -> [CrystalQuarryMove] {
    let position: CrystalQuarryPuzzle.Position =
        CrystalQuarryPuzzle.Position(plan: play.plan, actionsSpent: play.actionsSpent)
    return CrystalQuarryPuzzle(level: play.level).moves(in: position)
}

/// The legal play actions of `play` drawn from by the seeded walks: a select of every other plane, and every legal
/// split on the selected plane and lift.
private func legalActions(_ play: CrystalQuarryPlay) -> [CrystalQuarryAction] {
    var actions: [CrystalQuarryAction] = []
    for plane in play.level.planes where plane != play.selected { actions.append(.select(plane)) }
    for move in legalMoves(play) {
        switch move {
        case .split(let cell, let plane):
            if plane == play.selected { actions.append(.split(cell)) }
        case .lift(let cell):
            actions.append(.lift(cell))
        }
    }
    return actions
}

/// Applies a random legal action (selects included) to `play`; false when none is legal.
private func applyRandomAction(_ play: inout CrystalQuarryPlay, _ random: inout SeededRandom) throws -> Bool {
    let actions: [CrystalQuarryAction] = legalActions(play)
    guard !actions.isEmpty else { return false }
    try play.apply(actions[random.int(0...(actions.count - 1))], expecting: play.fingerprint)
    return true
}

/// Applies a random legal move (its plane selected first when needed) to `play`; false when none is legal.
private func applyRandomMove(_ play: inout CrystalQuarryPlay, _ random: inout SeededRandom) throws -> Bool {
    let moves: [CrystalQuarryMove] = legalMoves(play)
    guard !moves.isEmpty else { return false }
    try applyMove(&play, moves[random.int(0...(moves.count - 1))])
    return true
}

/// Applies `move` to `play` as the player would: a select of its plane first when it is a split on another plane.
private func applyMove(_ play: inout CrystalQuarryPlay, _ move: CrystalQuarryMove) throws {
    switch move {
    case .split(let cell, let plane):
        if plane != play.selected { try play.apply(.select(plane), expecting: play.fingerprint) }
        try play.apply(.split(cell), expecting: play.fingerprint)
    case .lift(let cell):
        try play.apply(.lift(cell), expecting: play.fingerprint)
    }
}

/// The plan after `move` on `plan`, or nil when the kernel refuses it (stage and budget ignored), through the play's
/// own rule with the move's plane selected.
private func kernelChanged(_ level: CrystalQuarryLevel, _ plan: CrystalQuarryPlan,
                           _ move: CrystalQuarryMove) -> CrystalQuarryPlan? {
    switch move {
    case .split(let cell, let plane):
        return try? CrystalQuarryPlay.changed(level, plan: plan, selected: plane, by: .split(cell)).plan
    case .lift(let cell):
        return try? CrystalQuarryPlay.changed(level, plan: plan, selected: level.planes[0], by: .lift(cell)).plan
    }
}

/// Every planning step of `plan` on `level`, legal or not, written here: one cell of each piece of the plan (every
/// cell of a piece names the same piece to the kernel, so its first cell in (row, column) order stands for it), split
/// by every plane of the cleavage set, and lifted.
private func bruteCandidates(_ level: CrystalQuarryLevel, _ plan: CrystalQuarryPlan) -> [CrystalQuarryMove] {
    let pieces: [[CrystalQuarryCell]] = CrystalQuarryRock.pieces(level, splits: plan.splits)
    var named: Set<CrystalQuarryCell> = []
    var result: [CrystalQuarryMove] = []
    for row in 0..<level.height {
        for column in 0..<level.width where !named.contains(pieces[row][column]) {
            named.insert(pieces[row][column])
            let cell: CrystalQuarryCell = CrystalQuarryCell(column: column, row: row)
            for plane in level.planes { result.append(.split(cell, plane)) }
            result.append(.lift(cell))
        }
    }
    return result
}

/// The independent brute force: every plan reachable from `plan` within min(`actionsLeft`, 2) planning steps the
/// kernel accepts (``bruteCandidates(_:_:)`` through the play's own rule), judged with the full report; the length
/// of the shortest winning sequence (nil: none).
private func bruteShortest(_ level: CrystalQuarryLevel, from plan: CrystalQuarryPlan, actionsLeft: Int) -> Int? {
    let cap: Int = min(2, actionsLeft)
    guard cap >= 1 else { return nil }
    var reached: Set<CrystalQuarryPlan> = [plan]
    var firsts: [CrystalQuarryPlan] = []
    var found: Bool = false
    for move in bruteCandidates(level, plan) {
        guard let next = kernelChanged(level, plan, move), !reached.contains(next) else { continue }
        reached.insert(next)
        firsts.append(next)
        if !found && CrystalQuarryRock.report(level, plan: next).wins { found = true }
    }
    if found { return 1 }
    guard cap >= 2 else { return nil }
    for middle in firsts {
        for move in bruteCandidates(level, middle) {
            guard let next = kernelChanged(level, middle, move), !reached.contains(next) else { continue }
            reached.insert(next)
            if CrystalQuarryRock.report(level, plan: next).wins { return 2 }
        }
    }
    return nil
}

/// The search of clarification Q1 written here on the puzzle contract (`moves(in:)`, `apply(_:to:)` and
/// `isSolved(_:)`): the first winning sequence of one, else two, legal moves within min(actions left, 2), each new plan
/// judged once (the current one never), and the plans judged; no bound.
private func referenceSearch(_ play: CrystalQuarryPlay) -> (moves: [CrystalQuarryMove]?, work: Int) {
    let puzzle: CrystalQuarryPuzzle = CrystalQuarryPuzzle(level: play.level)
    let current: CrystalQuarryPuzzle.Position =
        CrystalQuarryPuzzle.Position(plan: play.plan, actionsSpent: play.actionsSpent)
    var seen: Set<CrystalQuarryPlan> = [play.plan]
    var work: Int = 0
    if play.actionsLeft < 1 { return (nil, 0) }
    let firsts: [CrystalQuarryMove] = puzzle.moves(in: current)
    for first in firsts {
        guard let next = puzzle.apply(first, to: current), !seen.contains(next.plan) else { continue }
        seen.insert(next.plan)
        work += 1
        if puzzle.isSolved(next) { return ([first], work) }
    }
    if play.actionsLeft < 2 { return (nil, work) }
    for first in firsts {
        guard let middle = puzzle.apply(first, to: current) else { continue }
        for second in puzzle.moves(in: middle) {
            guard let next = puzzle.apply(second, to: middle), !seen.contains(next.plan) else { continue }
            seen.insert(next.plan)
            work += 1
            if puzzle.isSolved(next) { return ([first, second], work) }
        }
    }
    return (nil, work)
}

/// The plans after the first k of `certified`'s moves, k = 0 … m, written here by playing them.
private func prefixPlans(_ certified: HintCertified) throws -> [CrystalQuarryPlan] {
    var play: CrystalQuarryPlay = try hintOpening(certified.level)
    var result: [CrystalQuarryPlan] = [play.plan]
    for move in certified.moves {
        try applyMove(&play, move)
        result.append(play.plan)
    }
    return result
}

/// The play of `certified` brought to the plan after its first `k` witness moves.
private func playAtPrefix(_ certified: HintCertified, _ k: Int) throws -> CrystalQuarryPlay {
    var play: CrystalQuarryPlay = try hintOpening(certified.level)
    for index in 0..<k { try applyMove(&play, certified.moves[index]) }
    return play
}

/// A random legal move of `play` to a plan that is none of `prefixes` and does not win, or nil.
private func offMove(_ play: CrystalQuarryPlay, prefixes: [CrystalQuarryPlan],
                     _ random: inout SeededRandom) -> CrystalQuarryMove? {
    var off: [CrystalQuarryMove] = []
    for move in legalMoves(play) {
        guard let next = kernelChanged(play.level, play.plan, move) else { continue }
        if prefixes.contains(next) { continue }
        if CrystalQuarryRock.report(play.level, plan: next).wins { continue }
        off.append(move)
    }
    guard !off.isEmpty else { return nil }
    return off[random.int(0...(off.count - 1))]
}

/// Follows exact (level 3) hints from `start` until the play ends, committing when hinted; the problems found (empty:
/// won, every hinted action accepted, every text as written here, the play unchanged by every hint), the planning
/// actions spent following them and the actions followed.
private func followHints(_ start: CrystalQuarryPlay, certified: [CrystalQuarryMove]?,
                         label: String) -> (problems: [String], spent: Int, actions: [CrystalQuarryAction]) {
    var play: CrystalQuarryPlay = start
    var followed: [CrystalQuarryAction] = []
    for _ in 0..<30 {
        if play.stage == .won { return ([], play.actionsSpent - start.actionsSpent, followed) }
        let before: CrystalQuarryPlay = play
        let hint: CrystalQuarryHint? = CrystalQuarryHints.hint(level: 3, play: play, certified: certified)
        let plan: CrystalQuarryHintPlan? = CrystalQuarryHints.plan(play, certified: certified)
        let spent: Int = play.actionsSpent - start.actionsSpent
        guard play == before else { return (["\(label): the hint changed the play"], spent, followed) }
        guard let hint, let action = hint.action, let plan else {
            return (["\(label): no hint action with \(play.actionsLeft) actions left"], spent, followed)
        }
        if action == .commit {
            if hint.kind != .commit || hint.text != CrystalQuarryHint.commitText || !play.report.wins {
                return (["\(label): commit hint \(hint.text)"], spent, followed)
            }
        } else {
            guard let first = plan.moves.first else { return (["\(label): empty plan, \(action)"], spent, followed) }
            let texts: [String] = expectedHintTexts(first, selected: play.selected, level: play.level)
            if hint.text != texts[2] { return (["\(label): text \(hint.text)"], spent, followed) }
            if action != expectedHintAction(first, selected: play.selected) {
                return (["\(label): action \(action) for \(first)"], spent, followed)
            }
        }
        do {
            try play.apply(action, expecting: play.fingerprint)
            followed.append(action)
        } catch {
            return (["\(label): hinted \(action) refused: \(error)"], spent, followed)
        }
    }
    let spent: Int = play.actionsSpent - start.actionsSpent
    if play.stage == .won { return ([], spent, followed) }
    return (["\(label): not won after following hints (\(play.stage))"], spent, followed)
}

/// The failure causes in the order the aimed draws use them.
private let hintCauses: [String] = ["energy", "cleaved", "carried", "collapse", "buried"]

/// A spot of the catalog where one legal move fails with a cause: the level (0-based index), the witness prefix k
/// (0: the opening, m: the certified plan), the cause and the moves that fail with it.
fileprivate struct AimedSpot: Sendable {
    /// The level's 0-based index in manifest order.
    let levelIndex: Int
    /// The witness prefix the move starts from.
    let prefix: Int
    /// The failure cause.
    let cause: String
    /// The legal moves from that prefix whose plan fails with the cause, in the puzzle contract's order.
    let moves: [CrystalQuarryMove]
}

/// Every spot of the catalog (one legal move from the opening, a witness prefix or the certified plan), computed once
/// per process.
private let aimedSpots: Result<[AimedSpot], any Error> = Result {
    let levels: [HintCertified] = try hintLevels()
    var result: [AimedSpot] = []
    for index in levels.indices {
        let certified: HintCertified = levels[index]
        let level: CrystalQuarryLevel = certified.level
        let puzzle: CrystalQuarryPuzzle = CrystalQuarryPuzzle(level: level)
        let prefixes: [CrystalQuarryPlan] = try prefixPlans(certified)
        for k in 0..<prefixes.count {
            let position: CrystalQuarryPuzzle.Position =
                CrystalQuarryPuzzle.Position(plan: prefixes[k], actionsSpent: k)
            var byCause: [[CrystalQuarryMove]] = [[], [], [], [], []]
            for move in puzzle.moves(in: position) {
                guard let next = kernelChanged(level, prefixes[k], move) else { continue }
                guard let failure = CrystalQuarryRock.report(level, plan: next).failure else { continue }
                guard let slot = hintCauses.firstIndex(of: causeName(failure)) else { continue }
                byCause[slot].append(move)
            }
            for slot in 0..<hintCauses.count where !byCause[slot].isEmpty {
                result.append(AimedSpot(levelIndex: index, prefix: k, cause: hintCauses[slot], moves: byCause[slot]))
            }
        }
    }
    return result
}

/// The legal moves of `play` whose plan fails with `cause`.
private func aimedMoves(_ play: CrystalQuarryPlay, cause: String) -> [CrystalQuarryMove] {
    var aimed: [CrystalQuarryMove] = []
    for move in legalMoves(play) {
        guard let next = kernelChanged(play.level, play.plan, move) else { continue }
        guard let failure = CrystalQuarryRock.report(play.level, plan: next).failure else { continue }
        if causeName(failure) == cause { aimed.append(move) }
    }
    return aimed
}

/// A play of the catalog brought to a plan that fails with `cause`, the levels searched from `startIndex` (0-based,
/// wrapping over the catalog): one aimed move from the opening, a witness prefix or the certified plan of the first
/// level that has one, else two moves from an opening; nil when no level has either.
private func aimedPlay(_ levels: [HintCertified], cause: String, startIndex: Int,
                       _ random: inout SeededRandom) throws -> CrystalQuarryPlay? {
    let spots: [AimedSpot] = try aimedSpots.get()
    for offset in 0..<levels.count {
        let index: Int = (startIndex + offset) % levels.count
        for spot in spots where spot.levelIndex == index && spot.cause == cause {
            var play: CrystalQuarryPlay = try playAtPrefix(levels[index], spot.prefix)
            try applyMove(&play, spot.moves[random.int(0...(spot.moves.count - 1))])
            return play
        }
    }
    for offset in 0..<levels.count {
        let opening: CrystalQuarryPlay = try hintOpening(levels[(startIndex + offset) % levels.count].level)
        for first in legalMoves(opening) {
            var play: CrystalQuarryPlay = opening
            try applyMove(&play, first)
            let aimed: [CrystalQuarryMove] = aimedMoves(play, cause: cause)
            if aimed.isEmpty { continue }
            try applyMove(&play, aimed[random.int(0...(aimed.count - 1))])
            return play
        }
    }
    return nil
}

@Suite struct CrystalQuarryHintsTests {
    /// The seed of this feature's draws.
    static let seed: UInt64 = 2_535

    // MARK: Certified plans

    @Test func storedWitnessesAreTheCertifiedPlansOfLevels1To3() throws {
        for number in 1...3 {
            let generated: CrystalQuarryGeneratedLevel = try CrystalQuarryExperienceCore.generated(number: number)
            let stored: HintCertified = try hintLevels()[number - 1]
            #expect(stored.number == number)
            #expect(stored.level == generated.level, "level \(number)")
            #expect(stored.actions == generated.solution.actions, "level \(number)")
            #expect(stored.moves == generated.solution.moves, "level \(number)")
            #expect(generated.solution.actions.last == .commit)
        }
    }

    // MARK: Exact hints from every opening

    /// Exact hints from every opening of band `band` (levels 20 · band + 1 … 20 · band + 20) replay the certified
    /// witness's action list and win within the certified count.
    @Test(arguments: [0, 1, 2, 3, 4])
    func exactHintsFromTheOpeningWin(band: Int) throws {
        let all: [HintCertified] = try hintLevels()
        #expect(all.count == 100)
        let lengths: [Int] = [2, 2, 3, 3, 4]
        for certified in all[(band * 20)..<(band * 20 + 20)] {
            let number: Int = certified.number
            let opening: CrystalQuarryPlay = try hintOpening(certified.level)
            let plan: CrystalQuarryHintPlan? = CrystalQuarryHints.plan(opening, certified: certified.moves)
            #expect(plan == CrystalQuarryHintPlan(moves: certified.moves), "level \(number): plan")
            #expect(certified.moves.count == lengths[band], "level \(number): witness length")
            guard let first = certified.moves.first else { continue }
            let texts: [String] = expectedHintTexts(first, selected: opening.selected, level: certified.level)
            let action: CrystalQuarryAction = expectedHintAction(first, selected: opening.selected)
            for hintLevel in 1...3 {
                let hint: CrystalQuarryHint? =
                    CrystalQuarryHints.hint(level: hintLevel, play: opening, certified: certified.moves)
                #expect(hint?.level == hintLevel, "level \(number)")
                #expect(hint?.action == action, "level \(number)")
                #expect(hint?.kind == CrystalQuarryHint.kind(of: action), "level \(number)")
                #expect(hint?.text == texts[hintLevel - 1], "level \(number) hint level \(hintLevel)")
            }
            let followed: (problems: [String], spent: Int, actions: [CrystalQuarryAction]) =
                followHints(opening, certified: certified.moves, label: "level \(number)")
            #expect(followed.problems.isEmpty, "\(followed.problems)")
            #expect(followed.spent == certified.moves.count, "level \(number): spent \(followed.spent)")
            #expect(followed.spent <= certified.level.budget, "level \(number)")
            #expect(followed.actions == certified.actions, "level \(number): actions followed")
        }
    }

    // MARK: Seeded reachable states

    /// 25 seeded reachable states of group `group` (seed 2_535 + group): every hint is accepted by the kernel.
    @Test(arguments: [0, 1, 2, 3, 4, 5, 6, 7])
    func hintsOfReachableStatesAreAccepted(group: Int) throws {
        let all: [HintCertified] = try hintLevels()
        var random: SeededRandom = SeededRandom(seed: Self.seed + UInt64(group))
        for index in 0..<25 {
            let certified: HintCertified = all[random.int(0...99)]
            let label: String = "group \(group) state \(index) level \(certified.number)"
            var play: CrystalQuarryPlay = try hintOpening(certified.level)
            let steps: Int = random.int(0...4)
            for _ in 0..<steps {
                if !(try applyRandomAction(&play, &random)) { break }
            }
            if play.canUndo && random.int(0...3) == 0 { try play.undo() }
            let before: CrystalQuarryPlay = play
            let hintLevel: Int = random.int(1...3)
            guard let hint = CrystalQuarryHints.hint(level: hintLevel, play: play, certified: certified.moves) else {
                Issue.record("\(label): no hint while playing")
                continue
            }
            #expect(play == before, "\(label): the hint changed the play")
            let searched: (plan: CrystalQuarryHintPlan?, work: Int) =
                CrystalQuarryHints.search(play, workBound: CrystalQuarryHints.workBound)
            #expect(searched.work <= CrystalQuarryHints.workBound, "\(label): work \(searched.work)")
            switch hint.kind {
            case .commit:
                #expect(play.report.wins, "\(label): commit hinted on a losing plan")
                #expect(hint.action == .commit && hint.text == CrystalQuarryHint.commitText, "\(label)")
                var committing: CrystalQuarryPlay = play
                try committing.apply(.commit, expecting: committing.fingerprint)
                #expect(committing.stage == .won, "\(label)")
            case .stuck:
                #expect(hint.action == nil && hint.text == CrystalQuarryHint.stuckText, "\(label)")
                let brute: Int? = bruteShortest(play.level, from: play.plan, actionsLeft: play.actionsLeft)
                #expect(brute == nil, "\(label): stuck, yet a win in \(brute ?? 0)")
            case .retry, .rotate:
                Issue.record("\(label): \(hint.kind) while playing")
            case .select, .split, .lift:
                guard let action = hint.action else {
                    Issue.record("\(label): no action")
                    continue
                }
                guard let plan = CrystalQuarryHints.plan(play, certified: certified.moves),
                      let first = plan.moves.first else {
                    Issue.record("\(label): no plan behind the hint")
                    continue
                }
                #expect(action == expectedHintAction(first, selected: play.selected), "\(label)")
                let texts: [String] = expectedHintTexts(first, selected: play.selected, level: play.level)
                #expect(hint.text == texts[hintLevel - 1], "\(label)")
                #expect(plan.moves.count <= play.actionsLeft, "\(label)")
                var accepted: CrystalQuarryPlay = play
                do {
                    try accepted.apply(action, expecting: accepted.fingerprint)
                } catch {
                    Issue.record("\(label): hinted \(action) refused: \(error)")
                }
                var following: CrystalQuarryPlay = play
                do {
                    for step in plan.moves { try applyMove(&following, step) }
                    try following.apply(.commit, expecting: following.fingerprint)
                } catch {
                    Issue.record("\(label): plan refused: \(error)")
                }
                #expect(following.stage == .won, "\(label): plan did not win")
            }
            #expect(play == before, "\(label): the play changed")
        }
    }

    // MARK: Seeded failures

    /// 125 seeded failures of quarter `quarter` (seed 2_535 + 100 + quarter) cover all five causes and are explained
    /// with their true values.
    @Test(arguments: [0, 1, 2, 3])
    func failuresAreExplainedWithTrueValues(quarter: Int) throws {
        let all: [HintCertified] = try hintLevels()
        var random: SeededRandom = SeededRandom(seed: Self.seed + 100 + UInt64(quarter))
        var causes: Set<String> = []
        var explained: Int = 0
        for index in 0..<125 {
            var failing: CrystalQuarryPlay? = nil
            if index % 5 == 4 {
                let cause: String = hintCauses[(index / 5) % 5]
                failing = try aimedPlay(all, cause: cause, startIndex: quarter * 25 + (index / 5) % 25, &random)
                #expect(failing != nil, "quarter \(quarter): no level fails with \(cause)")
            } else {
                for _ in 0..<60 {
                    let certified: HintCertified = all[quarter * 25 + random.int(0...24)]
                    var play: CrystalQuarryPlay = try hintOpening(certified.level)
                    let steps: Int = random.int(1...4)
                    for _ in 0..<steps {
                        if !(try applyRandomMove(&play, &random)) { break }
                    }
                    if play.canUndo && random.int(0...3) == 0 {
                        try play.undo()
                        if random.int(0...1) == 0 { try play.redo() }
                    }
                    if !play.report.wins {
                        failing = play
                        break
                    }
                }
            }
            guard var play = failing else {
                Issue.record("quarter \(quarter) failure \(index): none drawn")
                continue
            }
            let judged: CrystalQuarryReport = CrystalQuarryRock.report(play.level, plan: play.plan)
            try play.apply(.commit, expecting: play.fingerprint)
            if random.int(0...2) == 0 { try play.handle(.showResult) }
            let label: String = "quarter \(quarter) failure \(index)"
            guard let failure = play.failure, let expected = judged.failure else {
                Issue.record("\(label): no failure (\(play.stage))")
                continue
            }
            #expect(failure == expected, "\(label)")
            let problems: [String] = untrueValues(failure, report: judged, level: play.level)
            #expect(problems.isEmpty, "\(label): \(problems)")
            let explanation: CrystalQuarryFailureExplanation? = CrystalQuarryFailureExplanation(play: play)
            #expect(explanation?.failure == failure, "\(label)")
            let text: String = expectedExplanation(failure, level: play.level)
            #expect(explanation?.text == text, "\(label): \(explanation?.text ?? "nil")")
            #expect(explanation?.text == CrystalQuarryFailureExplanation.sentence(failure, level: play.level)
                .map { $0 + " Undo the last action or retry the level." }, "\(label)")
            let before: CrystalQuarryPlay = play
            let hint: CrystalQuarryHint? = CrystalQuarryHints.hint(level: random.int(1...3), play: play, certified: nil)
            #expect(hint?.kind == .retry && hint?.action == nil, "\(label)")
            #expect(hint?.text == CrystalQuarryHint.failedText, "\(label)")
            #expect(play == before, "\(label): the hint changed the play")
            causes.insert(causeName(failure))
            explained += 1
        }
        #expect(explained == 125)
        #expect(causes == Set(hintCauses), "quarter \(quarter): causes \(causes.sorted())")
    }

    // MARK: Off the witness prefix

    /// From the certified plan and from the opening of every level of group `group` (levels 10 · group + 1 … 10 ·
    /// group + 10), each followed by a legal move off the witness prefix that does not win: the plan exists exactly
    /// when a brute force finds a win within min(actions left, 2), with that length; it wins through the kernel; the
    /// search equals the reference search; a work bound below its work returns nil.
    @Test(arguments: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9])
    func searchOffTheWitnessPrefixFindsTheShortestWin(group: Int) throws {
        let all: [HintCertified] = try hintLevels()
        var random: SeededRandom = SeededRandom(seed: Self.seed + 200 + UInt64(group))
        var bounded: Int = 0
        var checked: Int = 0
        var wins: Int = 0
        for certified in all[(group * 10)..<(group * 10 + 10)] {
            let prefixes: [CrystalQuarryPlan] = try prefixPlans(certified)
            for base in [certified.moves.count, 0] {
                var play: CrystalQuarryPlay = try playAtPrefix(certified, base)
                let label: String = "level \(certified.number) from prefix \(base)"
                guard let move = offMove(play, prefixes: prefixes, &random) else {
                    #expect(base != 0, "\(label): no off move from the opening")
                    continue
                }
                checked += 1
                try applyMove(&play, move)
                #expect(CrystalQuarryHints.remainingCertified(play.plan, level: play.level,
                                                              certified: certified.moves) == nil, "\(label)")
                let before: CrystalQuarryPlay = play
                let plan: CrystalQuarryHintPlan? = CrystalQuarryHints.plan(play, certified: certified.moves)
                #expect(play == before, "\(label): the plan changed the play")
                let brute: Int? = bruteShortest(play.level, from: play.plan, actionsLeft: play.actionsLeft)
                #expect(plan?.moves.count == brute, "\(label): plan \(String(describing: plan)), brute \(brute ?? 0)")
                if let plan {
                    wins += 1
                    var following: CrystalQuarryPlay = play
                    do {
                        for step in plan.moves { try applyMove(&following, step) }
                        try following.apply(.commit, expecting: following.fingerprint)
                    } catch {
                        Issue.record("\(label): plan refused: \(error)")
                    }
                    #expect(following.stage == .won, "\(label): plan did not win")
                }
                let searched: (plan: CrystalQuarryHintPlan?, work: Int) =
                    CrystalQuarryHints.search(play, workBound: CrystalQuarryHints.workBound)
                let reference: (moves: [CrystalQuarryMove]?, work: Int) = referenceSearch(play)
                #expect(searched.plan?.moves == reference.moves, "\(label): search sequence")
                #expect(searched.work == reference.work, "\(label): search work")
                #expect(searched.plan == plan, "\(label)")
                #expect(reference.work <= CrystalQuarryHints.workBound, "\(label): work \(reference.work)")
                if searched.work >= 1 {
                    let refused: CrystalQuarryHintPlan? =
                        CrystalQuarryHints.plan(play, certified: certified.moves, workBound: searched.work - 1)
                    #expect(refused == nil, "\(label): a bound below the work still found a plan")
                    #expect(CrystalQuarryHints.search(play, workBound: searched.work - 1).work == searched.work - 1)
                    bounded += 1
                }
            }
        }
        #expect(checked >= 10, "group \(group): \(checked) states off the prefix")
        #expect(bounded >= 10)
        #expect(wins <= checked)
    }

    // MARK: Hand cases

    @Test func stagesWithoutAHintAndTheRetryHint() throws {
        let all: [HintCertified] = try hintLevels()
        let tutorial: HintCertified = all[0]
        #expect(tutorial.level.tutorial)
        var loading: CrystalQuarryPlay = CrystalQuarryPlay(level: tutorial.level)
        #expect(CrystalQuarryHints.hint(level: 1, play: loading, certified: tutorial.moves) == nil)
        #expect(CrystalQuarryHints.plan(loading, certified: tutorial.moves) == nil)
        try loading.handle(.begin)
        #expect(loading.stage == .tutorial)
        #expect(CrystalQuarryHints.hint(level: 2, play: loading, certified: tutorial.moves) == nil)
        var paused: CrystalQuarryPlay = try hintOpening(tutorial.level)
        try paused.handle(.pause)
        #expect(CrystalQuarryHints.hint(level: 3, play: paused, certified: tutorial.moves) == nil)
        var won: CrystalQuarryPlay = try playAtPrefix(tutorial, tutorial.moves.count)
        let commitHint: CrystalQuarryHint? = CrystalQuarryHints.hint(level: 2, play: won, certified: tutorial.moves)
        #expect(commitHint == CrystalQuarryHint(level: 2, kind: .commit, action: .commit, text:
            "Every target is exposed, the gems are whole and the rock stands: commit the plan"))
        #expect(CrystalQuarryHints.plan(won, certified: tutorial.moves) == CrystalQuarryHintPlan(moves: []))
        try won.apply(.commit, expecting: won.fingerprint)
        #expect(won.stage == .won)
        #expect(CrystalQuarryHints.hint(level: 1, play: won, certified: tutorial.moves) == nil)
        #expect(CrystalQuarryFailureExplanation(play: won) == nil)
        try won.handle(.showResult)
        #expect(CrystalQuarryHints.hint(level: 1, play: won, certified: tutorial.moves) == nil)
        #expect(CrystalQuarryFailureExplanation(play: won) == nil)
        var failed: CrystalQuarryPlay = try hintOpening(tutorial.level)
        #expect(CrystalQuarryFailureExplanation(play: failed) == nil)
        try failed.apply(.commit, expecting: failed.fingerprint)
        #expect(failed.stage == .failed)
        let retry: CrystalQuarryHint? = CrystalQuarryHints.hint(level: 9, play: failed, certified: nil)
        #expect(retry == CrystalQuarryHint(level: 3, kind: .retry, action: nil,
                                           text: "Undo the last action or retry the level."))
        var shown: CrystalQuarryPlay = failed
        try shown.handle(.showResult)
        #expect(CrystalQuarryHints.hint(level: 0, play: shown, certified: nil)?.kind == .retry)
        #expect(CrystalQuarryFailureExplanation(play: shown) != nil)
        try failed.undo()
        #expect(failed.stage == .playing)
        #expect(CrystalQuarryHints.hint(level: 1, play: failed, certified: tutorial.moves)?.action
            == expectedHintAction(tutorial.moves[0], selected: failed.selected))
    }

    @Test func level3OpensWithASelectThenItsSplit() throws {
        let third: HintCertified = try hintLevels()[2]
        var play: CrystalQuarryPlay = try hintOpening(third.level)
        let plane: CrystalQuarryPlane = CrystalQuarryPlane(direction: .horizontal, offset: 2)
        #expect(third.moves == [.split(CrystalQuarryCell(column: 0, row: 0), plane),
                                .lift(CrystalQuarryCell(column: 0, row: 2))])
        #expect(play.selected != plane)
        let texts: [String] = [
            "Choose another cleavage plane", "Choose a horizontal plane", "Choose horizontal plane 2"
        ]
        for hintLevel in 1...3 {
            let hint: CrystalQuarryHint? = CrystalQuarryHints.hint(level: hintLevel, play: play, certified: third.moves)
            #expect(hint == CrystalQuarryHint(level: hintLevel, kind: .select, action: .select(plane),
                                              text: texts[hintLevel - 1]))
        }
        try play.apply(.select(plane), expecting: play.fingerprint)
        // A select spends nothing and keeps the plan on the witness prefix: the split comes next.
        let split: CrystalQuarryHint? = CrystalQuarryHints.hint(level: 3, play: play, certified: third.moves)
        #expect(split == CrystalQuarryHint(level: 3, kind: .split, action: .split(CrystalQuarryCell(column: 0, row: 0)),
                                           text: "Split piece (0, 0) along horizontal plane 2"))
        // Selecting yet another plane does not take the plan off the prefix either: the select is hinted again.
        var other: CrystalQuarryPlay = play
        for candidate in third.level.planes where candidate != plane {
            try other.apply(.select(candidate), expecting: other.fingerprint)
            break
        }
        #expect(CrystalQuarryHints.plan(other, certified: third.moves) == CrystalQuarryHintPlan(moves: third.moves))
        #expect(CrystalQuarryHints.hint(level: 1, play: other, certified: third.moves)?.action == .select(plane))
    }

    @Test func stuckWithNoActionLeft() throws {
        let all: [HintCertified] = try hintLevels()
        var found: Bool = false
        for certified in all where !found {
            var play: CrystalQuarryPlay = try hintOpening(certified.level)
            var moved: Bool = true
            while play.actionsLeft > 0 && moved {
                moved = false
                for move in legalMoves(play) {
                    guard let next = kernelChanged(play.level, play.plan, move) else { continue }
                    if CrystalQuarryRock.report(play.level, plan: next).wins { continue }
                    try applyMove(&play, move)
                    moved = true
                    break
                }
            }
            guard play.actionsLeft == 0, !play.report.wins else { continue }
            let hint: CrystalQuarryHint? = CrystalQuarryHints.hint(level: 3, play: play, certified: certified.moves)
            #expect(hint?.kind == .stuck && hint?.action == nil, "level \(certified.number)")
            #expect(hint?.text
                == "No way to win was found in the actions left: undo the last action or retry the level.")
            #expect(CrystalQuarryHints.plan(play, certified: certified.moves) == nil)
            #expect(CrystalQuarryHints.search(play, workBound: CrystalQuarryHints.workBound).work == 0)
            found = true
        }
        #expect(found)
    }

    @Test func prefixRuleTakesLiftsAsASetAndIgnoresTheSelection() throws {
        let all: [HintCertified] = try hintLevels()
        var checked: Int = 0
        for certified in all {
            // The first two witness lifts in a row (29 levels of the catalog have such a pair).
            var pair: Int? = nil
            for index in 0..<(certified.moves.count - 1) where pair == nil {
                if case .lift = certified.moves[index], case .lift = certified.moves[index + 1] { pair = index }
            }
            guard let first = pair else { continue }
            // Played in the other order they reach the same plan (lifts are a set): still on the prefix.
            var play: CrystalQuarryPlay = try playAtPrefix(certified, first)
            try applyMove(&play, certified.moves[first + 1])
            try applyMove(&play, certified.moves[first])
            let remaining: [CrystalQuarryMove] = Array(certified.moves[(first + 2)...])
            let plan: CrystalQuarryHintPlan? = CrystalQuarryHints.plan(play, certified: certified.moves)
            #expect(plan == CrystalQuarryHintPlan(moves: remaining), "level \(certified.number)")
            if remaining.isEmpty { #expect(play.report.wins, "level \(certified.number)") }
            checked += 1
        }
        #expect(checked >= 20)
        // A certified plan the kernel refuses carries no prefix.
        let first: HintCertified = all[0]
        let opening: CrystalQuarryPlay = try hintOpening(first.level)
        let off: CrystalQuarryCell = CrystalQuarryCell(column: first.level.width, row: 0)
        #expect(CrystalQuarryHints.remainingCertified(opening.plan, level: first.level, certified: [.lift(off)]) == nil)
        #expect(CrystalQuarryHints.remainingCertified(opening.plan, level: first.level, certified: []) == nil)
        #expect(CrystalQuarryHints.remainingCertified(opening.plan, level: first.level,
                                                      certified: first.moves) == first.moves)
        // With no certified plan the search alone answers, and from the opening it finds the two-move witness length.
        let searched: CrystalQuarryHintPlan? = CrystalQuarryHints.plan(opening, certified: nil)
        #expect(searched?.moves.count == bruteShortest(first.level, from: opening.plan,
                                                        actionsLeft: opening.actionsLeft))
    }

    /// Without the certified plan, from the plan one and two witness moves short of the certified plan on every level,
    /// the bounded search finds a winning plan (one exists: the witness's rest) of the brute force's shortest length,
    /// within the remaining count, and it wins through the kernel.
    @Test func searchFindsAWinWithinTwoActionsWhenOneExists() throws {
        let all: [HintCertified] = try hintLevels()
        var found: Int = 0
        for certified in all {
            for short in 1...2 {
                let play: CrystalQuarryPlay = try playAtPrefix(certified, certified.moves.count - short)
                let label: String = "level \(certified.number), \(short) short"
                let searched: (plan: CrystalQuarryHintPlan?, work: Int) =
                    CrystalQuarryHints.search(play, workBound: CrystalQuarryHints.workBound)
                #expect(searched.work <= CrystalQuarryHints.workBound, "\(label)")
                guard let plan = searched.plan else {
                    Issue.record("\(label): no plan")
                    continue
                }
                #expect(plan == CrystalQuarryHints.plan(play, certified: nil), "\(label)")
                let brute: Int? = bruteShortest(play.level, from: play.plan, actionsLeft: play.actionsLeft)
                #expect(plan.moves.count == brute && plan.moves.count <= short, "\(label)")
                var following: CrystalQuarryPlay = play
                for step in plan.moves { try applyMove(&following, step) }
                try following.apply(.commit, expecting: following.fingerprint)
                #expect(following.stage == .won, "\(label): plan did not win")
                found += 1
            }
        }
        #expect(found == 200)
    }

    @Test func hintTextsOfEveryKind() throws {
        let level: CrystalQuarryLevel = try hintLevels()[40].level
        let corners: [CrystalQuarryCell] = [
            CrystalQuarryCell(column: 0, row: 0), CrystalQuarryCell(column: level.width - 1, row: 0),
            CrystalQuarryCell(column: 0, row: level.height - 1),
            CrystalQuarryCell(column: level.width - 1, row: level.height - 1)
        ]
        let parts: [String] = ["in the upper left", "in the upper right", "in the lower left", "in the lower right"]
        let plane: CrystalQuarryPlane = level.planes[level.planes.count - 1]
        let other: CrystalQuarryPlane = level.planes[0]
        for index in 0..<4 {
            let cell: CrystalQuarryCell = corners[index]
            #expect(CrystalQuarryHint.quadrantWords(cell, on: level) == parts[index])
            let moves: [CrystalQuarryMove] = [.split(cell, plane), .lift(cell)]
            for move in moves {
                let texts: [String] = expectedHintTexts(move, selected: plane, level: level)
                #expect(CrystalQuarryHint.moveText(level: 0, move: move, on: level) == texts[0])
                #expect(CrystalQuarryHint.moveText(level: 1, move: move, on: level) == texts[0])
                #expect(CrystalQuarryHint.moveText(level: 2, move: move, on: level) == texts[1])
                #expect(CrystalQuarryHint.moveText(level: 3, move: move, on: level) == texts[2])
                #expect(CrystalQuarryHint.moveText(level: 7, move: move, on: level) == texts[2])
            }
        }
        let selects: [String] = expectedHintTexts(.split(corners[0], plane), selected: other, level: level)
        if plane != other {
            for hintLevel in 1...3 {
                #expect(CrystalQuarryHint.selectText(level: hintLevel, plane: plane) == selects[hintLevel - 1])
            }
        }
        let falling: CrystalQuarryPlane = CrystalQuarryPlane(direction: .falling, offset: 3)
        #expect(CrystalQuarryHint.selectText(level: 2, plane: falling) == "Choose a falling plane")
        #expect(CrystalQuarryHint.selectText(level: 3, plane: falling) == "Choose falling plane 3")
        let negative: CrystalQuarryPlane = CrystalQuarryPlane(direction: .falling, offset: -1)
        #expect(CrystalQuarryHint.selectText(level: 3, plane: negative) == "Choose falling plane \u{2212}1")
        #expect(CrystalQuarryHint.moveText(level: 3, move: .split(CrystalQuarryCell(column: 2, row: 1), falling),
                                           on: level) == "Split piece (2, 1) along falling plane 3")
        #expect(CrystalQuarryHint.moveText(level: 3, move: .lift(CrystalQuarryCell(column: 4, row: 2)), on: level)
            == "Lift piece (4, 2)")
        let off: CrystalQuarryCell = CrystalQuarryCell(column: level.width, row: 0)
        #expect(CrystalQuarryHint.moveText(level: 1, move: .lift(off), on: level) == nil)
        #expect(CrystalQuarryHint.moveText(level: 2, move: .split(off, plane), on: level) == nil)
        #expect(CrystalQuarryHint.kind(of: .select(plane)) == .select)
        #expect(CrystalQuarryHint.kind(of: .rotate) == .rotate)
        #expect(CrystalQuarryHint.kind(of: .split(off)) == .split)
        #expect(CrystalQuarryHint.kind(of: .lift(off)) == .lift)
        #expect(CrystalQuarryHint.kind(of: .commit) == .commit)
        #expect(CrystalQuarryHint.kind(of: .unsplit) == nil)
        #expect(CrystalQuarryHint.kind(of: .unlift(off)) == nil)
        #expect(CrystalQuarryHints.workBound == 2_000)
    }

    @Test func failureWordingOfEveryCause() throws {
        let level: CrystalQuarryLevel = try hintLevels()[0].level
        let piece: CrystalQuarryCell = CrystalQuarryCell(column: 2, row: 1)
        let plane: CrystalQuarryPlane = CrystalQuarryPlane(direction: .falling, offset: 3)
        var cases: [(CrystalQuarryFailure, String)] = [
            (.energy(step: 1, plane: plane, piece: piece, cost: 12, energyLeft: 9),
             "Split 2: falling plane 3 across piece (2, 1) costs 12, above the 9 energy left."),
            (.energy(step: 0, plane: CrystalQuarryPlane(direction: .rising, offset: -2), piece: piece, cost: 4,
                     energyLeft: 0),
             "Split 1: rising plane \u{2212}2 across piece (2, 1) costs 4, above the 0 energy left."),
            (.collapse(piece: CrystalQuarryCell(column: 0, row: 4)), "Piece (0, 4) unsupported.")
        ]
        for seam in 0..<level.seams.count {
            let joined: CrystalQuarrySeam = level.seams[seam]
            let a: CrystalQuarryCell = level.nodes[joined.a].cell
            let b: CrystalQuarryCell = level.nodes[joined.b].cell
            cases.append((.cleaved(step: 0, seam: seam), "Split 1 crosses " + (joined.critical ? "critical " : "")
                + "seam " + expectedCell(a) + " to " + expectedCell(b) + "."))
        }
        for node in 0..<level.nodes.count {
            let cell: CrystalQuarryCell = level.nodes[node].cell
            cases.append((.carried(piece: piece, node: node), "Lifting piece (2, 1) carries "
                + expectedGemWords(level.nodes[node].kind) + " " + expectedCell(cell) + " away."))
            if level.nodes[node].kind == .target {
                cases.append((.buried(node: node), "Target " + expectedCell(cell) + " buried."))
            }
        }
        for (failure, sentence) in cases {
            #expect(CrystalQuarryFailureExplanation.sentence(failure, level: level) == sentence)
            #expect(expectedExplanation(failure, level: level)
                == sentence + " " + CrystalQuarryFailureExplanation.advice)
        }
        #expect(CrystalQuarryFailureExplanation.advice == "Undo the last action or retry the level.")
        #expect(CrystalQuarryHint.failedText == CrystalQuarryFailureExplanation.advice)
    }
}
