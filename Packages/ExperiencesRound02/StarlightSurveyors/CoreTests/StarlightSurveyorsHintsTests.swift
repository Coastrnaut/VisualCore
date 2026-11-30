// StarlightSurveyorsHintsTests — feature 545 (R02-G25-05) T-R02G2505-002 (FR-R02G2505-002, 003, 008, 009, 010;
// SC-R02G2505-002, 003; clarifications Q1, Q3; research R1 … R5, R16). Hints and failure explanations of Starlight
// Surveyors. The 100 certified levels and their certified plans are read from the stored witnesses
// (docs/games/starlight-surveyors/levels/NNN.witness.json: the level's stored form and the solver's play actions —
// turns, zooms and locks, then the commit), once per test process; the certified puzzle moves are the actions without
// the commit, and levels 1 … 3 are compared with `StarlightSurveyorsExperienceCore.generated(number:)`.
//
// Per band of 20 levels: the hint plan from every opening is the certified witness; the level 1, 2 and 3 texts of the
// first hint match texts written here; following exact (level 3) hints, re-asked after every action, then the hinted
// commit wins spending exactly the certified turns and zooms (3, 4, 5, 6, 7 by band) within the budget, the actions
// followed are the witness's action list, and no hint changes the play; without the certified plan the search from the
// opening finds a plan of the certified length that wins through the kernel. 200 seeded reachable states (seed 2_545
// plus the group, 8 × 25: 0 … 4 random legal actions, unlocks included, from a random certified opening, sometimes
// one undone) get a hint the kernel accepts (the commit only when the report wins; stuck only when an independent
// brute force — depth-first over `StarlightSurveyorsPuzzle` positions, locks judged by `StarlightSurveyorsSky.report`,
// memo per (pose, locks, depth left) — finds no win within min(actions left, 8) turns and zooms), the plan then the
// commit wins, the search settles at most 15,000 states and no hint changes the play. 500 seeded failures (seed
// 2_545 + 100 plus the quarter, 4 × 125: random legal actions from a certified opening, some undone and redone, then
// the commit, some shown as a result, drawn until the commit fails; every fifth aimed at depth, edge, aperture, glare
// and unfinished in turn — depth by the shortest turn route, in practice budget 24 when the campaign budget is short;
// glare on levels 36 and 41) cover all five shapes in every quarter and are explained with their true checkpoint,
// star, lens, edge and measured values in the texts written here. Hand cases check the stages, the commit and stuck
// texts, a failing lock, no action left, the prefix rule (actions spent ignored), refused steps and unlock never
// suggested, the work bound and every failure wording. No clock; deterministic, explicit types, plain loops (CI
// type-check rule); no wall-clock asserts.
import Foundation
import Testing
import VisualCoreSimulation
@testable import StarlightSurveyorsCore

/// The repository's witness directory, found from this file (five levels up: CoreTests, StarlightSurveyors, the
/// package, Packages).
private let hintWitnessDirectory: URL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("docs/games/starlight-surveyors/levels", isDirectory: true)

/// The parts of a stored witness these tests use: the manifest number, the level and the play actions.
fileprivate struct HintWitness: Decodable {
    /// The manifest number.
    let number: Int
    /// The certified level (decoded under the level's own rules).
    let level: StarlightSurveyorsLevel
    /// The solver's play actions: turns, zooms and locks, then `commit`.
    let actions: [StarlightSurveyorsAction]
}

/// A certified level with its plan's play actions and puzzle moves.
fileprivate struct HintCertified: Sendable {
    /// The manifest number.
    let number: Int
    /// The level.
    let level: StarlightSurveyorsLevel
    /// The plan's play actions, the closing commit included.
    let actions: [StarlightSurveyorsAction]
    /// The plan's puzzle moves (turns, zooms, locks), no commit.
    let moves: [StarlightSurveyorsMove]
    /// The turns and zooms of the plan.
    var length: Int {
        var count: Int = 0
        for move in moves where move != .lock { count += 1 }
        return count
    }
}

/// The puzzle moves of the play actions `actions`, read here: turns, zooms and locks kept, the commit skipped.
private func movesOf(_ actions: [StarlightSurveyorsAction]) -> [StarlightSurveyorsMove] {
    var moves: [StarlightSurveyorsMove] = []
    for action in actions {
        switch action {
        case .turn(let axis, let step): moves.append(.turn(axis, step))
        case .zoom(let step): moves.append(.zoom(step))
        case .lock: moves.append(.lock)
        case .unlock, .commit: break
        }
    }
    return moves
}

/// The play action of a puzzle move, written here.
private func actionOf(_ move: StarlightSurveyorsMove) -> StarlightSurveyorsAction {
    switch move {
    case .turn(let axis, let step): return .turn(axis, step)
    case .zoom(let step): return .zoom(step)
    case .lock: return .lock
    }
}

/// The certified level `number` read from its stored witness.
private func readCertified(_ number: Int) throws -> HintCertified {
    let name: String = String(format: "%03d.witness.json", number)
    let data: Data = try Data(contentsOf: hintWitnessDirectory.appendingPathComponent(name))
    let witness: HintWitness = try JSONDecoder().decode(HintWitness.self, from: data)
    return HintCertified(number: witness.number, level: witness.level, actions: witness.actions,
                         moves: movesOf(witness.actions))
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
private func hintOpening(_ level: StarlightSurveyorsLevel) throws -> StarlightSurveyorsPlay {
    var play: StarlightSurveyorsPlay = StarlightSurveyorsPlay(level: level)
    try play.handle(.begin)
    if play.stage == .tutorial { try play.handle(.dismissTutorial) }
    return play
}

/// `level` with the practice budget 24 (the same sky, start, gimbals and checkpoints).
private func practiceLevel(_ level: StarlightSurveyorsLevel) throws -> StarlightSurveyorsLevel {
    try StarlightSurveyorsLevel(id: level.id, seed: level.seed, difficulty: level.difficulty, stars: level.stars,
                                lenses: level.lenses, near: level.near, zooms: level.zooms, zoom: level.start.zoom,
                                start: (x: level.start.x, y: level.start.y, z: level.start.z),
                                turnable: level.turnable, checkpoints: level.checkpoints, budget: 24,
                                tutorial: level.tutorial, refusingStartWin: false)
}

/// The puzzle position of `play`.
private func positionOf(_ play: StarlightSurveyorsPlay) -> StarlightSurveyorsPuzzle.Position {
    StarlightSurveyorsPuzzle.Position(pose: play.pose, locks: play.locks, actionsSpent: play.actionsSpent)
}

/// A whole number written here, with a true minus sign for negatives.
private func expectedNumber(_ value: Int) -> String {
    value < 0 ? "\u{2212}" + String(-value) : String(value)
}

/// An angle of `steps` 5° steps written here, "−15°".
private func expectedDegrees(_ steps: Int) -> String { expectedNumber(5 * steps) + "\u{00B0}" }

/// A zoom of `quarters` written here as a factor, "2×", "2.5×", "1.25×".
private func expectedZoom(_ quarters: Int) -> String {
    let tails: [String] = ["", ".25", ".5", ".75"]
    return String(quarters / 4) + tails[quarters % 4] + "\u{00D7}"
}

/// A pose written here, "x 30°, y −15°, z 0°, zoom 2.5×".
private func expectedPose(_ pose: StarlightSurveyorsPose) -> String {
    "x " + expectedDegrees(pose.x) + ", y " + expectedDegrees(pose.y) + ", z " + expectedDegrees(pose.z) + ", zoom "
        + expectedZoom(pose.zoom)
}

/// A fraction written here, "5/16", "−1/8", "3".
private func expectedFraction(_ value: StarlightSurveyorsFraction) -> String {
    value.denominator == 1 ? expectedNumber(value.numerator)
        : expectedNumber(value.numerator) + "/" + String(value.denominator)
}

/// The axis letter written here.
private func expectedAxis(_ axis: StarlightSurveyorsAxis) -> String {
    switch axis {
    case .x: return "x"
    case .y: return "y"
    case .z: return "z"
    }
}

/// The texts at levels 1, 2 and 3 of the hint for `move` from `position` on `level`, written here independently of
/// the hint engine (the pose reached computed here too).
private func expectedHintTexts(_ move: StarlightSurveyorsMove, position: StarlightSurveyorsPuzzle.Position,
                               level: StarlightSurveyorsLevel) -> [String] {
    let pose: StarlightSurveyorsPose = position.pose
    switch move {
    case .turn(let axis, let step):
        let which: String = "Turn gimbal " + expectedAxis(axis) + (step == .down ? " down" : " up")
        var angle: Int = pose.angle(axis) + step.rawValue
        if axis != .y { angle = (angle + 72) % 72 }
        return ["Turn a gimbal", which, which + " to " + expectedDegrees(angle)]
    case .zoom(let step):
        let which: String = step == .down ? "Zoom out" : "Zoom in"
        var reached: Int = pose.zoom
        if let index = level.zooms.firstIndex(of: pose.zoom) {
            let next: Int = index + step.rawValue
            if next >= 0 && next < level.zooms.count { reached = level.zooms[next] }
        }
        return ["Change the zoom", which, which + " to " + expectedZoom(reached)]
    case .lock:
        let which: String = "Lock checkpoint " + String(position.locks.count + 1)
        return ["Lock the checkpoint", which, which + " at " + expectedPose(pose)]
    }
}

/// The edge name written here.
private func expectedEdge(_ edge: StarlightSurveyorsEdge) -> String {
    switch edge {
    case .right: return "right"
    case .left: return "left"
    case .top: return "top"
    case .bottom: return "bottom"
    }
}

/// The explanation of `failure`, written here independently of the explanation and of the level's words.
private func expectedExplanation(_ failure: StarlightSurveyorsFailure) -> String {
    let sentence: String
    switch failure {
    case let .depth(checkpoint, star, depth, near):
        sentence = "Checkpoint " + String(checkpoint + 1) + ": star " + String(star + 1) + " depth "
            + expectedNumber(depth) + ", not beyond near depth " + String(near) + "."
    case let .edge(checkpoint, star, edge, overshoot):
        sentence = "Checkpoint " + String(checkpoint + 1) + ": star " + String(star + 1) + " projects "
            + expectedFraction(overshoot) + " beyond the " + expectedEdge(edge) + " edge."
    case let .aperture(checkpoint, star, lens, residual, allowed):
        sentence = "Checkpoint " + String(checkpoint + 1) + ": star " + String(star + 1) + " outside lens "
            + String(lens + 1) + ", residual " + expectedFraction(residual) + " of " + expectedFraction(allowed)
            + " allowed."
    case let .glare(checkpoint, star, lens, residual, allowed):
        sentence = "Checkpoint " + String(checkpoint + 1) + ": bright star " + String(star + 1)
            + " glares through lens " + String(lens + 1) + ", residual " + expectedFraction(residual) + " within "
            + expectedFraction(allowed) + "."
    case let .unfinished(checkpoint, locked, total):
        sentence = "Checkpoint " + String(checkpoint + 1) + " not locked: " + String(locked) + " of "
            + String(total) + " locked."
    }
    return sentence + " Undo the last action or retry the level."
}

/// The shape of `failure`: depth, edge, aperture, glare or unfinished.
private func shapeName(_ failure: StarlightSurveyorsFailure?) -> String {
    switch failure {
    case .depth: return "depth"
    case .edge: return "edge"
    case .aperture: return "aperture"
    case .glare: return "glare"
    case .unfinished: return "unfinished"
    case nil: return "none"
    }
}

/// The problems of `failure` against the checkpoint reports of `play`'s locked poses and the level (empty: every value
/// is true): a depth star's camera depth is the one named and not beyond the level's near depth; an edge star projects
/// beyond that edge by that overshoot; an aperture star projects inside the viewport, outside its lens, with that
/// residual and r²/256² allowed; a glare star is bright and glares through that lens with that residual while every
/// pair passes; an unfinished checkpoint is the first not locked.
private func untrueValues(_ failure: StarlightSurveyorsFailure, play: StarlightSurveyorsPlay) -> [String] {
    let level: StarlightSurveyorsLevel = play.level
    let total: Int = level.checkpoints.count
    var checkpoint: Int = 0
    switch failure {
    case let .depth(k, _, _, _), let .edge(k, _, _, _), let .aperture(k, _, _, _, _), let .glare(k, _, _, _, _):
        checkpoint = k
    case let .unfinished(k, locked, all):
        var problems: [String] = []
        if k != play.locks.count || locked != play.locks.count { problems.append("unfinished count") }
        if all != total || locked >= total { problems.append("unfinished total") }
        return problems
    }
    guard checkpoint >= 0 && checkpoint < play.locks.count && checkpoint < total else {
        return ["checkpoint \(checkpoint) not locked"]
    }
    let report: StarlightSurveyorsCheckpointReport =
        StarlightSurveyorsSky.checkpointReport(level, checkpoint: checkpoint, pose: play.locks[checkpoint],
                                               locked: true)
    var problems: [String] = []
    switch failure {
    case let .depth(_, star, depth, near):
        var found: Bool = false
        for pair in report.pairs where pair.star == star && !pair.projected && pair.camera.z == depth { found = true }
        if !found { problems.append("depth pair") }
        if near != level.near || depth > near { problems.append("depth near") }
    case let .edge(_, star, edge, overshoot):
        var found: Bool = false
        for pair in report.pairs where pair.star == star && pair.projected && pair.edge == edge
            && pair.overshoot == overshoot { found = true }
        if !found { problems.append("edge pair") }
    case let .aperture(_, star, lens, residual, allowed):
        var found: Bool = false
        for pair in report.pairs where pair.star == star && pair.lens == lens && pair.projected
            && pair.insideViewport && !pair.insideLens && pair.residual == residual { found = true }
        if !found { problems.append("aperture pair") }
        let radius: Int = level.lenses[lens].radius
        if allowed != StarlightSurveyorsFraction(radius * radius, 65_536) { problems.append("aperture allowed") }
    case let .glare(_, star, lens, residual, allowed):
        var found: Bool = false
        for glare in report.glare where glare.star == star && glare.lens == lens && glare.residual == residual {
            found = true
        }
        if !found { problems.append("glare entry") }
        if level.stars[star].kind != .bright { problems.append("glare star not bright") }
        for pair in report.pairs where !(pair.projected && pair.insideViewport && pair.insideLens) {
            problems.append("glare with a failing pair")
        }
        let radius: Int = level.lenses[lens].radius
        if allowed != StarlightSurveyorsFraction(radius * radius, 65_536) { problems.append("glare allowed") }
    case .unfinished:
        break
    }
    return problems
}

/// The legal play actions of `play` drawn from by the seeded walks: the legal puzzle moves (turns, zooms, lock) and
/// unlock when a checkpoint is locked.
private func legalActions(_ play: StarlightSurveyorsPlay) -> [StarlightSurveyorsAction] {
    var actions: [StarlightSurveyorsAction] = []
    for move in StarlightSurveyorsPuzzle(level: play.level).moves(in: positionOf(play)) {
        actions.append(actionOf(move))
    }
    if !play.locks.isEmpty { actions.append(.unlock) }
    return actions
}

/// Applies a random legal action (unlock included) to `play`; false when none is legal.
private func applyRandomAction(_ play: inout StarlightSurveyorsPlay, _ random: inout SeededRandom) throws -> Bool {
    let actions: [StarlightSurveyorsAction] = legalActions(play)
    guard !actions.isEmpty else { return false }
    try play.apply(actions[random.int(0...(actions.count - 1))], expecting: play.fingerprint)
    return true
}

/// The memo key of the brute force: a position without its actions spent, and the turns and zooms still allowed.
fileprivate struct BruteKey: Hashable {
    /// The pose.
    let pose: StarlightSurveyorsPose
    /// The locked poses in lock order.
    let locks: [StarlightSurveyorsPose]
    /// The turns and zooms still allowed.
    let depth: Int
}

/// The independent brute force: depth-first over the puzzle's positions (its `moves(in:)` and `apply(_:to:)`) from
/// `position` with at most `depth` more turns and zooms; a lock whose report names a failure other than unfinished is
/// cut off (it can never pass again without an unlock); a position with every checkpoint locked wins when the judge's
/// report wins. `failed` memoises the keys with no win; `nodes` counts the positions expanded.
private func bruteWins(_ puzzle: StarlightSurveyorsPuzzle, _ position: StarlightSurveyorsPuzzle.Position,
                       depth: Int, failed: inout Set<BruteKey>, nodes: inout Int) -> Bool {
    let level: StarlightSurveyorsLevel = puzzle.level
    if position.locks.count == level.checkpoints.count {
        return StarlightSurveyorsSky.report(level, pose: position.pose, locks: position.locks).wins
    }
    let key: BruteKey = BruteKey(pose: position.pose, locks: position.locks, depth: depth)
    if failed.contains(key) { return false }
    nodes += 1
    for move in puzzle.moves(in: position) {
        guard let next = puzzle.apply(move, to: position) else { continue }
        if move == .lock {
            let judged: StarlightSurveyorsFailure? =
                StarlightSurveyorsSky.report(level, pose: next.pose, locks: next.locks).failure
            if let judged, shapeName(judged) != "unfinished" { continue }
            if bruteWins(puzzle, next, depth: depth, failed: &failed, nodes: &nodes) { return true }
        } else if depth > 0 {
            if bruteWins(puzzle, next, depth: depth - 1, failed: &failed, nodes: &nodes) { return true }
        }
    }
    failed.insert(key)
    return false
}

/// Whether the brute force finds a win from `play` within min(actions left, 8) turns and zooms.
private func bruteFindsWin(_ play: StarlightSurveyorsPlay) -> Bool {
    let puzzle: StarlightSurveyorsPuzzle = StarlightSurveyorsPuzzle(level: play.level)
    var failed: Set<BruteKey> = []
    var nodes: Int = 0
    return bruteWins(puzzle, positionOf(play), depth: min(8, play.actionsLeft), failed: &failed, nodes: &nodes)
}

/// Follows exact (level 3) hints from `start` until the play ends, committing when hinted; the problems found (empty:
/// won, every hinted action accepted, every text as written here, the play unchanged by every hint), the turns and
/// zooms spent following them and the actions followed.
private func followHints(_ start: StarlightSurveyorsPlay, certified: [StarlightSurveyorsMove]?,
                         label: String) -> (problems: [String], spent: Int, actions: [StarlightSurveyorsAction]) {
    var play: StarlightSurveyorsPlay = start
    var followed: [StarlightSurveyorsAction] = []
    for _ in 0..<40 {
        let spent: Int = play.actionsSpent - start.actionsSpent
        if play.stage == .won { return ([], spent, followed) }
        let before: StarlightSurveyorsPlay = play
        let hint: StarlightSurveyorsHint? = StarlightSurveyorsHints.hint(level: 3, play: play, certified: certified)
        let plan: StarlightSurveyorsHintPlan? = StarlightSurveyorsHints.plan(play, certified: certified)
        guard play == before else { return (["\(label): the hint changed the play"], spent, followed) }
        guard let hint, let action = hint.action, let plan else {
            return (["\(label): no hint action with \(play.actionsLeft) actions left"], spent, followed)
        }
        if action == .commit {
            if hint.kind != .commit || hint.text != StarlightSurveyorsHint.commitText || !play.report.wins {
                return (["\(label): commit hint \(hint.text)"], spent, followed)
            }
        } else {
            guard let first = plan.moves.first else { return (["\(label): empty plan, \(action)"], spent, followed) }
            let texts: [String] = expectedHintTexts(first, position: positionOf(play), level: play.level)
            if hint.text != texts[2] { return (["\(label): text \(hint.text) not \(texts[2])"], spent, followed) }
            if action != actionOf(first) { return (["\(label): action \(action) for \(first)"], spent, followed) }
            if action == .unlock { return (["\(label): unlock hinted"], spent, followed) }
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

/// The play of `certified` on `level` (the certified level or its practice copy) brought to the position after its
/// first `k` witness moves.
private func playAtPrefix(_ certified: HintCertified, _ k: Int,
                          on level: StarlightSurveyorsLevel) throws -> StarlightSurveyorsPlay {
    var play: StarlightSurveyorsPlay = try hintOpening(level)
    for index in 0..<k { try play.apply(actionOf(certified.moves[index]), expecting: play.fingerprint) }
    return play
}

/// The first route found by a breadth-first walk over poses from `play`'s pose (turns in the contract's order, then
/// zooms unless `turnsOnly`; at most `limit` steps) to a pose where locking the next checkpoint makes the report name
/// a failure of `shape`; nil when none.
private func aimedRoute(_ play: StarlightSurveyorsPlay, shape: String, limit: Int,
                        turnsOnly: Bool) -> [StarlightSurveyorsMove]? {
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
            if shapeName(failure) == shape { return routes[pose] }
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

/// A play brought to a failed commit of `shape`, the levels tried in the order of `candidates` (0-based indices) and
/// the witness prefixes from a random one: unfinished — a witness prefix, then the commit; depth — the shortest turn
/// route to a depth failure, on the campaign level when its budget covers the route, else on the practice copy
/// (budget 24); edge, aperture and glare — the first route of turns and zooms within min(actions left, 8). Nil when no
/// candidate has one.
private func aimedFailure(_ levels: [HintCertified], shape: String, candidates: [Int],
                          _ random: inout SeededRandom) throws -> StarlightSurveyorsPlay? {
    for index in candidates {
        let certified: HintCertified = levels[index]
        let m: Int = certified.moves.count
        let offset: Int = random.int(0...(m - 1))
        for shift in 0..<m {
            let k: Int = (offset + shift) % m
            let campaign: StarlightSurveyorsPlay = try playAtPrefix(certified, k, on: certified.level)
            if shape == "unfinished" {
                var play: StarlightSurveyorsPlay = campaign
                try play.apply(.commit, expecting: play.fingerprint)
                return play
            }
            let route: [StarlightSurveyorsMove]?
            var level: StarlightSurveyorsLevel = certified.level
            if shape == "depth" {
                route = aimedRoute(campaign, shape: shape, limit: 24 - campaign.actionsSpent, turnsOnly: true)
                if let route, route.count > campaign.actionsLeft { level = try practiceLevel(certified.level) }
            } else {
                route = aimedRoute(campaign, shape: shape, limit: min(8, campaign.actionsLeft), turnsOnly: false)
            }
            guard let route else { continue }
            var play: StarlightSurveyorsPlay = try playAtPrefix(certified, k, on: level)
            for move in route { try play.apply(actionOf(move), expecting: play.fingerprint) }
            try play.apply(.lock, expecting: play.fingerprint)
            try play.apply(.commit, expecting: play.fingerprint)
            return play
        }
    }
    return nil
}

/// A play of a random certified opening brought to a failed commit by random legal actions (unlocks included), some
/// undone and redone; nil when 60 draws all win.
private func randomFailure(_ levels: [HintCertified], _ random: inout SeededRandom) throws -> StarlightSurveyorsPlay? {
    for _ in 0..<60 {
        let certified: HintCertified = levels[random.int(0...99)]
        var play: StarlightSurveyorsPlay = try hintOpening(certified.level)
        let count: Int = random.int(0...6)
        for _ in 0..<count {
            if !(try applyRandomAction(&play, &random)) { break }
            if random.int(0...5) == 0 && play.canUndo {
                try play.undo()
                if random.int(0...1) == 0 { try play.redo() }
            }
        }
        if random.int(0...2) == 0 && play.locks.count < play.level.checkpoints.count {
            try play.apply(.lock, expecting: play.fingerprint)
        }
        try play.apply(.commit, expecting: play.fingerprint)
        if play.stage == .failed { return play }
    }
    return nil
}

@Suite struct StarlightSurveyorsHintsTests {
    /// The seed of this feature's draws.
    static let seed: UInt64 = 2_545

    // MARK: Certified plans

    @Test func storedWitnessesAreTheCertifiedPlansOfLevels1To3() throws {
        for number in 1...3 {
            let generated: StarlightSurveyorsGeneratedLevel =
                try StarlightSurveyorsExperienceCore.generated(number: number)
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
    /// witness's action list and win with the certified turns and zooms; without the certified plan the search finds a
    /// plan of the certified length that wins through the kernel.
    @Test(arguments: [0, 1, 2, 3, 4])
    func exactHintsFromTheOpeningWin(band: Int) throws {
        let all: [HintCertified] = try hintLevels()
        #expect(all.count == 100)
        let lengths: [Int] = [3, 4, 5, 6, 7]
        for certified in all[(band * 20)..<(band * 20 + 20)] {
            let number: Int = certified.number
            let opening: StarlightSurveyorsPlay = try hintOpening(certified.level)
            let plan: StarlightSurveyorsHintPlan? = StarlightSurveyorsHints.plan(opening, certified: certified.moves)
            #expect(plan == StarlightSurveyorsHintPlan(moves: certified.moves), "level \(number): plan")
            #expect(certified.length == lengths[band], "level \(number): certified length")
            guard let first = certified.moves.first else { continue }
            let texts: [String] = expectedHintTexts(first, position: positionOf(opening), level: certified.level)
            let action: StarlightSurveyorsAction = actionOf(first)
            for hintLevel in 1...3 {
                let hint: StarlightSurveyorsHint? =
                    StarlightSurveyorsHints.hint(level: hintLevel, play: opening, certified: certified.moves)
                #expect(hint?.level == hintLevel, "level \(number)")
                #expect(hint?.action == action, "level \(number)")
                #expect(hint?.kind == StarlightSurveyorsHint.kind(of: action), "level \(number)")
                #expect(hint?.text == texts[hintLevel - 1], "level \(number) hint level \(hintLevel)")
            }
            let followed: (problems: [String], spent: Int, actions: [StarlightSurveyorsAction]) =
                followHints(opening, certified: certified.moves, label: "level \(number)")
            #expect(followed.problems.isEmpty, "\(followed.problems)")
            #expect(followed.spent == certified.length, "level \(number): spent \(followed.spent)")
            #expect(followed.spent <= certified.level.budget, "level \(number)")
            #expect(followed.actions == certified.actions, "level \(number): actions followed")
            // Without the certified plan: the search alone.
            let searched: (plan: StarlightSurveyorsHintPlan?, work: Int) =
                StarlightSurveyorsHints.search(opening, workBound: StarlightSurveyorsHints.workBound)
            #expect(searched.work <= StarlightSurveyorsHints.workBound, "level \(number): work \(searched.work)")
            guard let found = searched.plan else {
                Issue.record("level \(number): the search found no plan")
                continue
            }
            var turns: Int = 0
            var replay: StarlightSurveyorsPlay = opening
            for move in found.moves {
                if move != .lock { turns += 1 }
                try replay.apply(actionOf(move), expecting: replay.fingerprint)
            }
            try replay.apply(.commit, expecting: replay.fingerprint)
            #expect(turns == certified.length, "level \(number): searched length \(turns)")
            #expect(replay.stage == .won, "level \(number): searched plan \(replay.stage)")
        }
    }

    // MARK: Seeded reachable states

    /// 25 seeded reachable states of group `group` (seed 2_545 + group): 0 … 4 random legal actions, unlocks included,
    /// from a random certified opening, sometimes one undone. Every exact hint is accepted by the kernel; the commit
    /// only when the report wins; stuck only when the brute force finds no win; the work stays within the bound.
    @Test(arguments: [0, 1, 2, 3, 4, 5, 6, 7])
    func seededReachableStatesGetAcceptedHints(group: Int) throws {
        let levels: [HintCertified] = try hintLevels()
        var random: SeededRandom = SeededRandom(seed: Self.seed + UInt64(group))
        for sample in 0..<25 {
            let certified: HintCertified = levels[random.int(0...99)]
            var play: StarlightSurveyorsPlay = try hintOpening(certified.level)
            let count: Int = random.int(0...4)
            for _ in 0..<count {
                if !(try applyRandomAction(&play, &random)) { break }
            }
            if random.int(0...3) == 0 && play.canUndo { try play.undo() }
            let label: String = "group \(group) sample \(sample) level \(certified.number)"
            let before: StarlightSurveyorsPlay = play
            let hint: StarlightSurveyorsHint? =
                StarlightSurveyorsHints.hint(level: 3, play: play, certified: certified.moves)
            let plan: StarlightSurveyorsHintPlan? = StarlightSurveyorsHints.plan(play, certified: certified.moves)
            let searched: (plan: StarlightSurveyorsHintPlan?, work: Int) =
                StarlightSurveyorsHints.search(play, workBound: StarlightSurveyorsHints.workBound)
            #expect(play == before, "\(label): the hint changed the play")
            #expect(searched.work <= StarlightSurveyorsHints.workBound, "\(label): work \(searched.work)")
            guard let hint else {
                Issue.record("\(label): no hint while playing")
                continue
            }
            #expect(hint.action != .unlock, "\(label)")
            switch hint.kind {
            case .stuck:
                #expect(plan == nil, "\(label)")
                #expect(hint.text == StarlightSurveyorsHint.stuckText, "\(label)")
                #expect(!bruteFindsWin(play), "\(label): stuck but the brute force finds a win")
            case .commit:
                #expect(play.report.wins, "\(label): commit hint without a win")
                #expect(plan?.moves.isEmpty == true, "\(label)")
            case .turn, .zoom, .lock:
                guard let plan, let first = plan.moves.first, let action = hint.action else {
                    Issue.record("\(label): no plan behind the hint")
                    continue
                }
                #expect(action == actionOf(first), "\(label)")
                let texts: [String] = expectedHintTexts(first, position: positionOf(play), level: play.level)
                #expect(hint.text == texts[2], "\(label)")
                var replay: StarlightSurveyorsPlay = play
                do {
                    for move in plan.moves { try replay.apply(actionOf(move), expecting: replay.fingerprint) }
                    try replay.apply(.commit, expecting: replay.fingerprint)
                } catch {
                    Issue.record("\(label): the plan was refused: \(error)")
                }
                #expect(replay.stage == .won, "\(label): the plan ends \(replay.stage)")
            case .retry:
                Issue.record("\(label): retry while playing")
            }
        }
    }

    // MARK: Failures

    /// 125 seeded failures of quarter `quarter` (seed 2_545 + 100 + quarter): every fifth aimed at depth, edge,
    /// aperture, glare and unfinished in turn, the rest drawn by random legal actions; each explained with its true
    /// values in the texts written here; all five shapes appear.
    @Test(arguments: [0, 1, 2, 3])
    func seededFailuresAreExplained(quarter: Int) throws {
        let levels: [HintCertified] = try hintLevels()
        var random: SeededRandom = SeededRandom(seed: Self.seed + 100 + UInt64(quarter))
        let shapes: [String] = ["depth", "edge", "aperture", "glare", "unfinished"]
        var seen: Set<String> = []
        var aimedIndex: Int = 0
        for sample in 0..<125 {
            var drawn: StarlightSurveyorsPlay?
            if sample % 5 == 4 {
                let shape: String = shapes[aimedIndex % 5]
                var candidates: [Int] = []
                if shape == "glare" {
                    candidates = aimedIndex % 2 == 0 ? [35, 40] : [40, 35]
                } else {
                    let first: Int = (quarter * 25 + aimedIndex * 3) % 100
                    for offset in 0..<100 { candidates.append((first + offset) % 100) }
                }
                drawn = try aimedFailure(levels, shape: shape, candidates: candidates, &random)
                #expect(shapeName(drawn?.failure) == shape, "quarter \(quarter) aimed \(shape)")
                aimedIndex += 1
            } else {
                drawn = try randomFailure(levels, &random)
            }
            guard var play = drawn else {
                Issue.record("quarter \(quarter) sample \(sample): no failure drawn")
                continue
            }
            let label: String = "quarter \(quarter) sample \(sample)"
            #expect(play.stage == .failed, "\(label)")
            guard let failure = play.failure else { continue }
            let judged: StarlightSurveyorsFailure? =
                StarlightSurveyorsSky.report(play.level, pose: play.pose, locks: play.locks).failure
            #expect(judged == failure, "\(label): the failure is not the one judged before the commit")
            if random.int(0...3) == 0 {
                try play.undo()
                try play.redo()
                #expect(play.failure == failure, "\(label): redo")
            }
            if random.int(0...2) == 0 { try play.handle(.showResult) }
            seen.insert(shapeName(failure))
            let explanation: StarlightSurveyorsFailureExplanation? = StarlightSurveyorsFailureExplanation(play: play)
            #expect(explanation?.failure == failure, "\(label)")
            #expect(explanation?.text == expectedExplanation(failure), "\(label): \(explanation?.text ?? "nil")")
            let problems: [String] = untrueValues(failure, play: play)
            #expect(problems.isEmpty, "\(label): \(problems)")
            let hint: StarlightSurveyorsHint? = StarlightSurveyorsHints.hint(level: 2, play: play, certified: nil)
            #expect(hint?.kind == .retry, "\(label)")
            #expect(hint?.text == StarlightSurveyorsHint.failedText, "\(label)")
            #expect(hint?.action == nil, "\(label)")
        }
        for shape in shapes { #expect(seen.contains(shape), "quarter \(quarter): no \(shape) failure") }
    }

    // MARK: Hand cases

    @Test func stagesDecideWhetherThereIsAHint() throws {
        let certified: HintCertified = try hintLevels()[0]
        #expect(certified.level.tutorial)
        var play: StarlightSurveyorsPlay = StarlightSurveyorsPlay(level: certified.level)
        #expect(StarlightSurveyorsHints.hint(level: 1, play: play, certified: certified.moves) == nil)
        #expect(StarlightSurveyorsHints.plan(play, certified: certified.moves) == nil)
        try play.handle(.begin)
        #expect(play.stage == .tutorial)
        #expect(StarlightSurveyorsHints.hint(level: 1, play: play, certified: certified.moves) == nil)
        try play.handle(.dismissTutorial)
        #expect(StarlightSurveyorsHints.hint(level: 1, play: play, certified: certified.moves)?.kind == .turn)
        try play.handle(.pause)
        #expect(StarlightSurveyorsHints.hint(level: 1, play: play, certified: certified.moves) == nil)
        try play.handle(.resume)
        let failedAtOnce: StarlightSurveyorsPlay = play
        for move in certified.moves { try play.apply(actionOf(move), expecting: play.fingerprint) }
        for hintLevel in 1...3 {
            let hint: StarlightSurveyorsHint? =
                StarlightSurveyorsHints.hint(level: hintLevel, play: play, certified: certified.moves)
            #expect(hint?.kind == .commit)
            #expect(hint?.action == .commit)
            #expect(hint?.text == "Every checkpoint is locked and every required star lies inside its lens: "
                + "commit the alignment")
        }
        #expect(StarlightSurveyorsHints.plan(play, certified: nil) == StarlightSurveyorsHintPlan(moves: []))
        #expect(StarlightSurveyorsFailureExplanation(play: play) == nil)
        try play.apply(.commit, expecting: play.fingerprint)
        #expect(play.stage == .won)
        #expect(StarlightSurveyorsHints.hint(level: 1, play: play, certified: certified.moves) == nil)
        #expect(StarlightSurveyorsFailureExplanation(play: play) == nil)
        try play.handle(.showResult)
        #expect(StarlightSurveyorsHints.hint(level: 1, play: play, certified: certified.moves) == nil)
        #expect(StarlightSurveyorsFailureExplanation(play: play) == nil)
        // A failed commit: retry at every level, also in the result.
        var failed: StarlightSurveyorsPlay = failedAtOnce
        try failed.apply(.commit, expecting: failed.fingerprint)
        #expect(failed.stage == .failed)
        for hintLevel in 0...4 {
            let hint: StarlightSurveyorsHint? =
                StarlightSurveyorsHints.hint(level: hintLevel, play: failed, certified: certified.moves)
            #expect(hint?.kind == .retry)
            #expect(hint?.action == nil)
            #expect(hint?.level == min(3, max(1, hintLevel)))
            #expect(hint?.text == "Undo the last action or retry the level.")
        }
        #expect(StarlightSurveyorsFailureExplanation(play: failed)?.text
            == "Checkpoint 1 not locked: 0 of 1 locked. Undo the last action or retry the level.")
        try failed.handle(.showResult)
        #expect(StarlightSurveyorsHints.hint(level: 1, play: failed, certified: certified.moves)?.kind == .retry)
        #expect(StarlightSurveyorsFailureExplanation(play: failed)?.failure
            == .unfinished(checkpoint: 0, locked: 0, total: 1))
    }

    @Test func levelOneTextsAreWrittenOut() throws {
        let certified: HintCertified = try hintLevels()[0]
        var play: StarlightSurveyorsPlay = try hintOpening(certified.level)
        #expect(play.pose == StarlightSurveyorsPose(x: 47, y: -4, z: 56, zoom: 10))
        let expected: [[String]] = [
            ["Turn a gimbal", "Turn gimbal x up", "Turn gimbal x up to 240\u{00B0}"],
            ["Turn a gimbal", "Turn gimbal z down", "Turn gimbal z down to 275\u{00B0}"],
            ["Change the zoom", "Zoom out", "Zoom out to 2\u{00D7}"],
            ["Lock the checkpoint", "Lock checkpoint 1",
             "Lock checkpoint 1 at x 240\u{00B0}, y \u{2212}20\u{00B0}, z 275\u{00B0}, zoom 2\u{00D7}"],
        ]
        #expect(certified.moves.count == expected.count)
        for index in certified.moves.indices {
            for hintLevel in 1...3 {
                let hint: StarlightSurveyorsHint? =
                    StarlightSurveyorsHints.hint(level: hintLevel, play: play, certified: certified.moves)
                #expect(hint?.text == expected[index][hintLevel - 1], "step \(index) level \(hintLevel)")
            }
            try play.apply(actionOf(certified.moves[index]), expecting: play.fingerprint)
        }
        #expect(StarlightSurveyorsHint.stuckText
            == "No way to win was found in the actions left: undo or unlock, or retry the level.")
        #expect(StarlightSurveyorsFailureExplanation.advice == "Undo the last action or retry the level.")
        #expect(StarlightSurveyorsHints.workBound == 15_000)
        #expect(StarlightSurveyorsHints.maxActions == 8)
    }

    @Test func aFailingLockIsStuckAtEveryLevel() throws {
        let certified: HintCertified = try hintLevels()[0]
        var play: StarlightSurveyorsPlay = try hintOpening(certified.level)
        try play.apply(.lock, expecting: play.fingerprint)
        #expect(!StarlightSurveyorsSolver.passes(play.level, checkpoint: 0, pose: play.locks[0]))
        for hintLevel in 1...3 {
            let hint: StarlightSurveyorsHint? =
                StarlightSurveyorsHints.hint(level: hintLevel, play: play, certified: certified.moves)
            #expect(hint?.kind == .stuck)
            #expect(hint?.action == nil)
            #expect(hint?.text == StarlightSurveyorsHint.stuckText)
        }
        #expect(StarlightSurveyorsHints.plan(play, certified: certified.moves) == nil)
        let searched: (plan: StarlightSurveyorsHintPlan?, work: Int) =
            StarlightSurveyorsHints.search(play, workBound: StarlightSurveyorsHints.workBound)
        #expect(searched.plan == nil)
        #expect(searched.work == 0)
        #expect(!bruteFindsWin(play))
        // Every checkpoint locked but failing: no move is left.
        #expect(StarlightSurveyorsPuzzle(level: play.level).moves(in: positionOf(play)).allSatisfy { $0 != .lock })
        // After an unlock the hint is back on the way.
        try play.apply(.unlock, expecting: play.fingerprint)
        let back: StarlightSurveyorsHint? =
            StarlightSurveyorsHints.hint(level: 3, play: play, certified: certified.moves)
        #expect(back?.action == actionOf(certified.moves[0]))
    }

    @Test func noActionLeftOnlyLocksCommitsOrIsStuck() throws {
        let levels: [HintCertified] = try hintLevels()
        var checked: Int = 0
        for certified in levels where certified.level.turnable.contains(.x) && checked < 10 {
            checked += 1
            var play: StarlightSurveyorsPlay = try hintOpening(certified.level)
            var step: StarlightSurveyorsStep = .up
            while play.actionsLeft > 0 {
                try play.apply(.turn(.x, step), expecting: play.fingerprint)
                step = step == .up ? .down : .up
            }
            let label: String = "level \(certified.number)"
            let hint: StarlightSurveyorsHint? =
                StarlightSurveyorsHints.hint(level: 3, play: play, certified: certified.moves)
            let searched: (plan: StarlightSurveyorsHintPlan?, work: Int) =
                StarlightSurveyorsHints.search(play, workBound: StarlightSurveyorsHints.workBound)
            #expect(searched.work <= certified.level.checkpoints.count + 1, "\(label): work \(searched.work)")
            switch hint?.kind {
            case .stuck:
                #expect(!bruteFindsWin(play), "\(label)")
            case .lock:
                #expect(StarlightSurveyorsSolver.passes(play.level, checkpoint: play.locks.count, pose: play.pose))
            case .commit:
                #expect(play.report.wins, "\(label)")
            default:
                Issue.record("\(label): hint \(String(describing: hint?.kind)) with no action left")
            }
        }
        #expect(checked == 10)
    }

    @Test func thePrefixRuleIgnoresActionsSpent() throws {
        let certified: HintCertified = try hintLevels()[59]
        var play: StarlightSurveyorsPlay = try hintOpening(certified.level)
        try play.apply(actionOf(certified.moves[0]), expecting: play.fingerprint)
        let axis: StarlightSurveyorsAxis = certified.level.turnable[0]
        let up: StarlightSurveyorsAction = .turn(axis, .up)
        let down: StarlightSurveyorsAction = .turn(axis, .down)
        let there: Bool = (try? StarlightSurveyorsPlay.changed(play.level, pose: play.pose, locks: play.locks,
                                                               by: up)) != nil
        try play.apply(there ? up : down, expecting: play.fingerprint)
        try play.apply(there ? down : up, expecting: play.fingerprint)
        #expect(play.actionsSpent == 3)
        let remaining: [StarlightSurveyorsMove] = Array(certified.moves.dropFirst())
        let plan: StarlightSurveyorsHintPlan? = StarlightSurveyorsHints.plan(play, certified: certified.moves)
        #expect(play.actionsLeft >= certified.length - 1)
        #expect(plan == StarlightSurveyorsHintPlan(moves: remaining))
    }

    @Test func refusedStepsAndUnlockAreNeverSuggested() throws {
        let certified: HintCertified = try hintLevels()[0]
        let level: StarlightSurveyorsLevel = certified.level
        let opening: StarlightSurveyorsPlay = try hintOpening(level)
        let start: StarlightSurveyorsPuzzle.Position = positionOf(opening)
        #expect(!level.turnable.contains(.y))
        #expect(StarlightSurveyorsHint.moveText(level: 3, move: .turn(.y, .up), position: start, on: level) == nil)
        #expect(StarlightSurveyorsHint.moveText(level: 1, move: .zoom(.up), position: start, on: level) == nil)
        #expect(StarlightSurveyorsHint.moveText(level: 2, move: .zoom(.down), position: start, on: level)
            == "Zoom out")
        let locked: StarlightSurveyorsPuzzle.Position =
            StarlightSurveyorsPuzzle.Position(pose: start.pose, locks: [start.pose], actionsSpent: 0)
        #expect(StarlightSurveyorsHint.moveText(level: 1, move: .lock, position: locked, on: level) == nil)
        let spent: StarlightSurveyorsPuzzle.Position =
            StarlightSurveyorsPuzzle.Position(pose: start.pose, locks: [], actionsSpent: level.budget)
        #expect(StarlightSurveyorsHint.moveText(level: 1, move: .turn(.x, .up), position: spent, on: level) == nil)
        #expect(StarlightSurveyorsHint.moveText(level: 9, move: .lock, position: spent, on: level)
            == "Lock checkpoint 1 at " + expectedPose(start.pose))
        #expect(StarlightSurveyorsHint.kind(of: .unlock) == nil)
        #expect(StarlightSurveyorsHint.kind(of: .turn(.x, .down)) == .turn)
        #expect(StarlightSurveyorsHint.kind(of: .zoom(.up)) == .zoom)
        #expect(StarlightSurveyorsHint.kind(of: .lock) == .lock)
        #expect(StarlightSurveyorsHint.kind(of: .commit) == .commit)
        // A y gimbal at its limit is never turned past it.
        let tilted: StarlightSurveyorsPuzzle.Position = StarlightSurveyorsPuzzle.Position(
            pose: StarlightSurveyorsPose(x: 0, y: 17, z: 0, zoom: 4), locks: [], actionsSpent: 0)
        let levels: [HintCertified] = try hintLevels()
        for other in levels where other.level.turnable.contains(.y) {
            #expect(StarlightSurveyorsHint.moveText(level: 1, move: .turn(.y, .up), position: tilted,
                                                    on: other.level) == nil)
            break
        }
    }

    @Test func theWorkBoundRefusesASearchBelowItsSpace() throws {
        let levels: [HintCertified] = try hintLevels()
        for number in [1, 50, 100] {
            let opening: StarlightSurveyorsPlay = try hintOpening(levels[number - 1].level)
            let full: (plan: StarlightSurveyorsHintPlan?, work: Int) =
                StarlightSurveyorsHints.search(opening, workBound: StarlightSurveyorsHints.workBound)
            #expect(full.plan != nil, "level \(number)")
            #expect(full.work > 1 && full.work <= StarlightSurveyorsHints.workBound, "level \(number)")
            let short: (plan: StarlightSurveyorsHintPlan?, work: Int) =
                StarlightSurveyorsHints.search(opening, workBound: full.work - 1)
            #expect(short.plan == nil, "level \(number)")
            #expect(short.work == full.work - 1, "level \(number)")
            #expect(StarlightSurveyorsHints.plan(opening, certified: nil, workBound: full.work - 1) == nil)
            #expect(StarlightSurveyorsHints.plan(opening, certified: nil, workBound: full.work) == full.plan)
            let stuck: StarlightSurveyorsHint? = StarlightSurveyorsHints.hint(level: 1, play: opening, certified: nil)
            #expect(stuck?.kind != .stuck, "level \(number)")
        }
    }

    @Test func everyFailureWordingIsWrittenOut() throws {
        let level: StarlightSurveyorsLevel = try hintLevels()[0].level
        let advice: String = " Undo the last action or retry the level."
        let cases: [(StarlightSurveyorsFailure, String)] = [
            (.depth(checkpoint: 0, star: 4, depth: 12, near: 16),
             "Checkpoint 1: star 5 depth 12, not beyond near depth 16."),
            (.depth(checkpoint: 1, star: 0, depth: -3, near: 16),
             "Checkpoint 2: star 1 depth \u{2212}3, not beyond near depth 16."),
            (.edge(checkpoint: 1, star: 2, edge: .right, overshoot: StarlightSurveyorsFraction(2, 16)),
             "Checkpoint 2: star 3 projects 1/8 beyond the right edge."),
            (.aperture(checkpoint: 1, star: 2, lens: 1, residual: StarlightSurveyorsFraction(5, 16),
                       allowed: StarlightSurveyorsFraction(1, 64)),
             "Checkpoint 2: star 3 outside lens 2, residual 5/16 of 1/64 allowed."),
            (.glare(checkpoint: 0, star: 3, lens: 0, residual: StarlightSurveyorsFraction(1, 512),
                    allowed: StarlightSurveyorsFraction(1, 256)),
             "Checkpoint 1: bright star 4 glares through lens 1, residual 1/512 within 1/256."),
            (.unfinished(checkpoint: 2, locked: 2, total: 3), "Checkpoint 3 not locked: 2 of 3 locked."),
        ]
        for (failure, sentence) in cases {
            #expect(StarlightSurveyorsFailureExplanation.sentence(failure, level: level) == sentence)
            #expect(expectedExplanation(failure) == sentence + advice)
        }
    }
}
