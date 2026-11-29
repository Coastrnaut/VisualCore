// CrystalQuarryRegressionSolverTests — feature 538 (R02-G24-08) T-R02G2408-002, agent B (FR-R02G2408-001, 002, 007;
// SC-R02G2408-001, 002; clarifications Q1, Q2, Q5). The solver regression of all 100 certified levels in ten
// parameterized tests of 10 levels each: the generated level (`CrystalQuarryExperienceCore.generated(number:)`) equals
// the level of its witness file in docs/games/crystal-quarry/levels part by part (id, seed, difficulty, lattice size,
// chunk seeds, bedrock, cleavage planes, node cells and kinds, seam endpoints and critical flags, energy, budget,
// tutorial) and by fingerprint; the witness's actions (the plan's selects, splits and lifts, then `commit`) replay on a
// fresh play (`freshPlay(of:)`: begun, the tutorial dismissed on levels 1 … 3) to a win on exactly the final `commit`
// and not before (no proper prefix of the planning actions followed by `commit` wins), within the energy and the
// action budget, with exactly its fingerprints (after `begin`, after `dismissTutorial` on levels 1 … 3, then one per
// action), its per-action plan digests (`CrystalQuarryWitness.digest(plan:selected:spent:)`) and its report;
// `CrystalQuarrySolver.solve` at the band's plan length (`CrystalQuarryBandProfile.band(_:).plan`: 2, 2, 3, 3, 4)
// returns exactly the witness's actions, with `countsByDepth[length − 1]` equal to the counterexample's `plans` and the
// sum of `countsByDepth` equal to the difficulty's `searchedBelow`, `nearestMissLoss`, `nearestMiss` and
// `nearestMissFailure` equal to the counterexample's `nearestMiss`, `plan` and `failure`, and `work` at most
// `CrystalQuarrySolver.workBound` (50,000; counted, never timed; the largest is 1,840, level 94) and equal to the
// witness difficulty's. The certified level comes from the experience core (one solver run, cached per process) and
// the regression runs the solver once more itself, so each level is solved twice. Witness files are read with the plain
// decoder (the level re-checked by its own rules; `verify()` is not run, the regression does the checking itself).
//
// The alterations (clarification Q2), each applied to a copy of level 1 (band 1, tutorial), 41 (band 3) or 81 (band 5)
// and each detected by the pure checker `CrystalQuarryRegressionSolverCheck.failures`, which returns every failure as
// a string naming the level and the part ("level 41: seam endpoint differs (…)"): the lattice size, a chunk seed's
// cell, the bedrock set, a cleavage plane, a node's cell, a node's kind, a seam's endpoint, a seam's critical flag, the
// energy, the action budget or the tutorial flag (each rebuilt through the public level initialiser, the first copy of
// a fixed candidate list the level rules accept whose fingerprint changes and whose other parts stay as stored; a
// refused construction is itself a failure naming the part); a plan action; a witness action (one the commit does not
// win with), a per-action fingerprint or a per-action plan digest; the counterexample's `plans` count. Cells, planes
// and values are chosen from the fixed seed 2_539 by one integer rule: indices are tried from seed mod count, around
// (no random source). The unaltered input gives no failure. Explicit types, plain loops (no nested closure literals;
// CI type-check rule), short runs. Modelled on ErosionPainterRegressionSolverTests (feature 528).
import Foundation
@testable import CrystalQuarryCore
import Testing

/// The helpers of the solver regression: witness files, the pure checker and the alteration builders.
private enum CrystalQuarryRegressionSolverCheck {
    /// The repository's witness directory, found from this file (five levels up: CoreTests, CrystalQuarry, the
    /// package, Packages).
    static let witnessDirectory: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("docs/games/crystal-quarry/levels", isDirectory: true)

    /// The seed that fixes which seed, node, seam, plane, direction, cell and value an alteration touches first.
    static let alterationSeed: UInt64 = 2_539

    /// The stored witness of manifest number `number`, read with the plain decoder.
    static func witness(_ number: Int) throws -> CrystalQuarryWitness {
        let name: String = String(format: "%03d.witness.json", number)
        let data: Data = try Data(contentsOf: witnessDirectory.appendingPathComponent(name))
        return try JSONDecoder().decode(CrystalQuarryWitness.self, from: data)
    }

    /// The failure string of `part` for `name`: "level N: <part> differs (detail)".
    static func failure(_ name: String, _ part: String, _ detail: String = "") -> String {
        let suffix: String = detail.isEmpty ? "" : " (\(detail))"
        return "\(name): \(part) differs\(suffix)"
    }

    /// The index of the first entry where `lhs` and `rhs` differ (the shorter count when one is a prefix).
    static func firstDifference<T: Equatable>(_ lhs: [T], _ rhs: [T]) -> Int {
        var index: Int = 0
        while index < min(lhs.count, rhs.count), lhs[index] == rhs[index] { index += 1 }
        return index
    }

    /// Cells in words: "(1, 7), (3, 4)", or "none".
    static func cellsText(_ cells: [CrystalQuarryCell]) -> String {
        if cells.isEmpty { return "none" }
        var words: [String] = []
        for cell in cells { words.append(cell.words) }
        return words.joined(separator: ", ")
    }

    /// The failure of the cell list `part` when `cells` and `stored` differ (count or first differing cell), else nil.
    static func cellListFailure(_ cells: [CrystalQuarryCell], stored: [CrystalQuarryCell], name: String,
                                part: String) -> String? {
        if cells == stored { return nil }
        if cells.count != stored.count {
            return failure(name, part, "\(cells.count) cells (\(cellsText(cells))), witness \(stored.count) "
                               + "(\(cellsText(stored)))")
        }
        let index: Int = firstDifference(cells, stored)
        return failure(name, part, "cell \(index + 1): \(cells[index].words), witness \(stored[index].words)")
    }

    /// Integers in words: "0, 2", or "none".
    static func numbersText(_ values: [Int]) -> String {
        if values.isEmpty { return "none" }
        var words: [String] = []
        for value in values { words.append(String(value)) }
        return words.joined(separator: ", ")
    }

    /// The failures of the gem nodes: their cells in stored order ("node cell"), then, with equal cells, their kinds
    /// ("node kind").
    static func nodeFailures(_ level: CrystalQuarryLevel, stored: CrystalQuarryLevel, name: String) -> [String] {
        var cells: [CrystalQuarryCell] = []
        var storedCells: [CrystalQuarryCell] = []
        for node in level.nodes { cells.append(node.cell) }
        for node in stored.nodes { storedCells.append(node.cell) }
        if let text: String = cellListFailure(cells, stored: storedCells, name: name, part: "node cell") {
            return [text]
        }
        for index in 0..<level.nodes.count where level.nodes[index].kind != stored.nodes[index].kind {
            return [failure(name, "node kind", "\(cells[index].words): \(level.nodes[index].kind.rawValue), witness "
                                + "\(stored.nodes[index].kind.rawValue)")]
        }
        return []
    }

    /// The failures of the seams: their endpoints in stored order ("seam endpoint"), then, with equal endpoints, their
    /// critical flags ("seam critical flag").
    static func seamFailures(_ level: CrystalQuarryLevel, stored: CrystalQuarryLevel, name: String) -> [String] {
        if level.seams.count != stored.seams.count {
            return [failure(name, "seam endpoint", "\(level.seams.count) seams, witness \(stored.seams.count)")]
        }
        for index in 0..<level.seams.count {
            let seam: CrystalQuarrySeam = level.seams[index]
            let storedSeam: CrystalQuarrySeam = stored.seams[index]
            if seam.a != storedSeam.a || seam.b != storedSeam.b {
                return [failure(name, "seam endpoint", "seam \(index + 1): nodes \(seam.a + 1) to \(seam.b + 1), "
                                    + "witness \(storedSeam.a + 1) to \(storedSeam.b + 1)")]
            }
        }
        for index in 0..<level.seams.count where level.seams[index].critical != stored.seams[index].critical {
            return [failure(name, "seam critical flag", "seam \(index + 1): critical \(level.seams[index].critical), "
                                + "witness \(stored.seams[index].critical)")]
        }
        return []
    }

    /// The failure of the cleavage planes when they differ (count or first differing plane), else nil.
    static func planeFailure(_ level: CrystalQuarryLevel, stored: CrystalQuarryLevel, name: String) -> String? {
        if level.planes == stored.planes { return nil }
        if level.planes.count != stored.planes.count {
            return failure(name, "cleavage plane", "\(level.planes.count) planes, witness \(stored.planes.count)")
        }
        let index: Int = firstDifference(level.planes, stored.planes)
        return failure(name, "cleavage plane", "plane \(index + 1): \(level.planes[index].words), witness "
                           + "\(stored.planes[index].words)")
    }

    /// The failure of one whole-number part, else nil.
    static func valueFailure(_ value: Int, stored: Int, name: String, part: String) -> String? {
        value == stored ? nil : failure(name, part, "\(value), witness \(stored)")
    }

    /// Every disagreement of `level` with the stored level, each naming the level and the part, in this order: the id,
    /// seed and difficulty, the lattice size, the chunk seeds, the bedrock set, the cleavage planes, the node cells
    /// and kinds, the seam endpoints and critical flags, the energy, the action budget, the tutorial flag and the
    /// fingerprint.
    static func levelFailures(_ level: CrystalQuarryLevel, stored: CrystalQuarryLevel, name: String) -> [String] {
        var found: [String] = []
        if level.id != stored.id { found.append(failure(name, "id", "\(level.id), witness \(stored.id)")) }
        if level.seed != stored.seed { found.append(failure(name, "seed", "\(level.seed), witness \(stored.seed)")) }
        if let text: String = valueFailure(level.difficulty, stored: stored.difficulty, name: name,
                                           part: "difficulty") { found.append(text) }
        if level.width != stored.width || level.height != stored.height {
            found.append(failure(name, "lattice size", "\(level.width) × \(level.height), witness \(stored.width) × "
                                    + "\(stored.height)"))
        }
        if let text: String = cellListFailure(level.seeds, stored: stored.seeds, name: name, part: "chunk seed") {
            found.append(text)
        }
        if level.bedrock != stored.bedrock {
            found.append(failure(name, "bedrock", "seeds \(numbersText(level.bedrock)), witness "
                                    + "\(numbersText(stored.bedrock))"))
        }
        if let text: String = planeFailure(level, stored: stored, name: name) { found.append(text) }
        found.append(contentsOf: nodeFailures(level, stored: stored, name: name))
        found.append(contentsOf: seamFailures(level, stored: stored, name: name))
        if let text: String = valueFailure(level.energy, stored: stored.energy, name: name, part: "energy") {
            found.append(text)
        }
        if let text: String = valueFailure(level.budget, stored: stored.budget, name: name, part: "action budget") {
            found.append(text)
        }
        if level.tutorial != stored.tutorial {
            found.append(failure(name, "tutorial flag", "\(level.tutorial), witness \(stored.tutorial)"))
        }
        if level.fingerprint != stored.fingerprint { found.append(failure(name, "level fingerprint")) }
        return found
    }

    /// The planning actions of `actions` (every action but a final `commit`).
    static func planning(_ actions: [CrystalQuarryAction]) -> [CrystalQuarryAction] {
        actions.last == .commit ? Array(actions.dropLast()) : actions
    }

    /// The splits and lifts among `actions` (the actions that spend the budget).
    static func spending(_ actions: [CrystalQuarryAction]) -> Int {
        var count: Int = 0
        for action in actions where CrystalQuarryPlay.spends(action) { count += 1 }
        return count
    }

    /// An action in words for messages.
    static func actionText(_ action: CrystalQuarryAction) -> String {
        switch action {
        case .select(let plane): return "select \(plane.words)"
        case .rotate: return "rotate"
        case .split(let cell): return "split \(cell.words)"
        case .unsplit: return "unsplit"
        case .lift(let cell): return "lift \(cell.words)"
        case .unlift(let cell): return "unlift \(cell.words)"
        case .commit: return "commit"
        }
    }

    /// Whether `actions` replay on a fresh play of `level` (begun, the tutorial dismissed) to a win; a refused action
    /// is no win.
    static func replayWins(_ level: CrystalQuarryLevel, _ actions: [CrystalQuarryAction]) -> Bool {
        switch CrystalQuarryWitness.replay(level, actions: actions) {
        case .refused: return false
        case .played(let play, _, _): return play.stage == .won
        }
    }

    /// The failures of the witness's own shape: at least one split or lift, then exactly one `commit` last, every
    /// action before it a select, split or lift.
    static func shapeFailures(_ witness: CrystalQuarryWitness, name: String) -> [String] {
        var found: [String] = []
        let steps: [CrystalQuarryAction] = planning(witness.actions)
        if witness.actions.count < 2 || spending(steps) < 1 {
            found.append(failure(name, "witness action", "\(witness.actions.count) actions, "
                                    + "\(spending(steps)) splits or lifts"))
        }
        if witness.actions.last != .commit {
            found.append(failure(name, "witness action", "the last is not the commit"))
        }
        for index in 0..<steps.count {
            switch steps[index] {
            case .select, .split, .lift: continue
            case .rotate, .unsplit, .unlift, .commit:
                found.append(failure(name, "witness action", "action \(index + 1): \(actionText(steps[index]))"))
            }
        }
        return found
    }

    /// The failures of the replay of the witness's actions on a fresh play of `level`: a win on the final commit
    /// within the energy and the action budget, with exactly the stored digests, fingerprints and report.
    static func replayFailures(_ level: CrystalQuarryLevel, witness: CrystalQuarryWitness, name: String) -> [String] {
        var found: [String] = []
        let steps: [CrystalQuarryAction] = planning(witness.actions)
        switch CrystalQuarryWitness.replay(level, actions: witness.actions) {
        case .refused(let error):
            found.append(failure(name, "witness action", "replay refused (\(error.reasonCode))"))
        case .played(let play, let fingerprints, let digests):
            if play.stage != .won {
                found.append(failure(name, "witness action", "replay does not win (stage \(play.stage.rawValue))"))
            }
            let spent: Int = play.actionsSpent
            if spent != spending(steps) || spent > level.budget {
                found.append(failure(name, "action budget", "spent \(spent) of \(level.budget)"))
            }
            if play.report.energyLeft < 0 || play.report.energySpent > level.energy {
                found.append(failure(name, "energy", "spent \(play.report.energySpent) of \(level.energy)"))
            }
            if digests != witness.digests {
                found.append(failure(name, "per-action plan digest",
                                     "digest \(firstDifference(digests, witness.digests) + 1)"))
            }
            if fingerprints != witness.fingerprints {
                found.append(failure(name, "per-action fingerprint",
                                     "fingerprint \(firstDifference(fingerprints, witness.fingerprints) + 1)"))
            }
            if play.stage == .won {
                let report: CrystalQuarryWitnessReport = CrystalQuarryWitnessReport(level: level, report: play.report)
                if report != witness.report {
                    found.append(failure(name, "report", "outcome \(report.outcome), targets exposed "
                                            + "\(report.targetsExposed), witness outcome \(witness.report.outcome), "
                                            + "targets exposed \(witness.report.targetsExposed)"))
                }
            }
        }
        return found
    }

    /// The failures of the solver's run against the witness: exactly the witness's actions, the counterexample's
    /// plans at the depth below the plan, nearest miss loss, plan and failure, the difficulty's plans searched below
    /// and work, and work within ``CrystalQuarrySolver/workBound``.
    static func solutionFailures(_ solution: CrystalQuarrySolution?, witness: CrystalQuarryWitness,
                                 name: String) -> [String] {
        guard let solution: CrystalQuarrySolution = solution else {
            return [failure(name, "plan action", "the solver finds no plan")]
        }
        var found: [String] = []
        let counterexample: CrystalQuarryCounterexample = witness.counterexample
        if solution.actions != witness.actions {
            let action: Int = firstDifference(solution.actions, witness.actions) + 1
            found.append(failure(name, "plan action", "action \(action) of \(solution.actions.count), witness "
                                    + "\(witness.actions.count) actions"))
        }
        let length: Int = solution.length
        if length < 1 || solution.countsByDepth.count != length {
            found.append(failure(name, "plans by depth", "\(solution.countsByDepth.count) depths, length \(length)"))
        } else if solution.countsByDepth[length - 1] != counterexample.plans {
            found.append(failure(name, "counterexample plans count",
                                 "\(counterexample.plans), solver \(solution.countsByDepth[length - 1])"))
        }
        if length - 1 != counterexample.depth {
            found.append(failure(name, "counterexample depth", "\(counterexample.depth), solver \(length - 1)"))
        }
        if solution.nearestMissLoss != counterexample.nearestMiss {
            found.append(failure(name, "counterexample nearest miss",
                                 "\(counterexample.nearestMiss), solver \(solution.nearestMissLoss)"))
        }
        if solution.nearestMiss != counterexample.plan {
            found.append(failure(name, "counterexample plan", "the solver's nearest miss is another plan"))
        }
        if solution.nearestMissFailure != counterexample.failure {
            found.append(failure(name, "counterexample failure", "the solver's nearest miss fails otherwise"))
        }
        var searched: Int = 0
        for count in solution.countsByDepth { searched += count }
        if searched != witness.difficulty.searchedBelow {
            found.append(failure(name, "plans searched", "solver \(searched), witness "
                                    + "\(witness.difficulty.searchedBelow)"))
        }
        if solution.work > CrystalQuarrySolver.workBound {
            found.append(failure(name, "solver work", "\(solution.work) exceeds \(CrystalQuarrySolver.workBound)"))
        }
        if solution.work != witness.difficulty.work {
            found.append(failure(name, "solver work", "\(solution.work), witness \(witness.difficulty.work)"))
        }
        return found
    }

    /// Every failure of `level`, its stored `witness` and the solver's `solution` for `level`, each a string naming the
    /// level and the part; empty when the level equals the witness's level, the witness's actions replay on a fresh
    /// play to a win on exactly the final commit and not before, within the energy and the budget, with exactly its
    /// fingerprints, digests and report, and the solution matches the witness and its counterexample. The level parts
    /// come first, then the witness's actions, digests and fingerprints, then the counterexample and the solution, so
    /// an altered part is the first failure. A replay the play refuses is a failure, never a crash. Pure.
    static func failures(level: CrystalQuarryLevel, witness: CrystalQuarryWitness,
                         solution: CrystalQuarrySolution?) -> [String] {
        let name: String = "level \(witness.number)"
        var found: [String] = levelFailures(level, stored: witness.level, name: name)
        found.append(contentsOf: shapeFailures(witness, name: name))
        let steps: [CrystalQuarryAction] = planning(witness.actions)

        // Not before: no proper prefix of the planning actions followed by the commit wins.
        for count in 0..<steps.count {
            let prefix: [CrystalQuarryAction] = Array(steps.prefix(count)) + [CrystalQuarryAction.commit]
            if replayWins(level, prefix) {
                found.append(failure(name, "witness action", "the commit wins after \(count) actions"))
            }
        }
        found.append(contentsOf: replayFailures(level, witness: witness, name: name))

        // The counterexample: one planning action below the plan, its nearest miss failing as stored.
        let counterexample: CrystalQuarryCounterexample = witness.counterexample
        if counterexample.depth != spending(steps) - 1 {
            found.append(failure(name, "counterexample depth",
                                 "\(counterexample.depth), witness splits and lifts \(spending(steps))"))
        }
        let miss: CrystalQuarryReport = CrystalQuarryRock.report(level, plan: counterexample.plan)
        if miss.wins || miss.failure != counterexample.failure {
            found.append(failure(name, "counterexample failure", "the nearest miss fails otherwise"))
        } else if level.failureDescription(counterexample.failure) != counterexample.failureWords {
            found.append(failure(name, "counterexample failure", "the words differ"))
        } else if CrystalQuarrySolver.loss(level, miss) != counterexample.nearestMiss {
            found.append(failure(name, "counterexample nearest miss", "the nearest miss loses otherwise"))
        }
        found.append(contentsOf: solutionFailures(solution, witness: witness, name: name))
        return found
    }

    // MARK: Alteration builders

    /// The editable parts of a level, rebuilt through the public level initialiser by ``build()``.
    struct LevelParts {
        /// The level the parts came from (id, seed and difficulty are kept).
        let source: CrystalQuarryLevel
        /// The lattice width W.
        var width: Int
        /// The lattice height H.
        var height: Int
        /// The chunk seeds in level order.
        var seeds: [CrystalQuarryCell]
        /// The bedrock seed indices.
        var bedrock: [Int]
        /// The gem nodes in stored order.
        var nodes: [CrystalQuarryNode]
        /// The seams, naming nodes by their stored index.
        var seams: [CrystalQuarrySeam]
        /// The cleavage planes.
        var planes: [CrystalQuarryPlane]
        /// The energy.
        var energy: Int
        /// The action budget.
        var budget: Int
        /// The tutorial flag.
        var tutorial: Bool

        /// The parts of `level`, unchanged.
        init(_ level: CrystalQuarryLevel) {
            source = level
            width = level.width
            height = level.height
            seeds = level.seeds
            bedrock = level.bedrock
            nodes = level.nodes
            seams = level.seams
            planes = level.planes
            energy = level.energy
            budget = level.budget
            tutorial = level.tutorial
        }

        /// The level of these parts, checked by the level rules (the "targets exposed" rule included).
        func build() throws(CrystalQuarryError) -> CrystalQuarryLevel {
            try CrystalQuarryLevel(id: source.id, seed: source.seed, difficulty: source.difficulty, width: width,
                                   height: height, seeds: seeds, bedrock: bedrock, nodes: nodes, seams: seams,
                                   planes: planes, energy: energy, budget: budget, tutorial: tutorial)
        }
    }

    /// The indices 0 ..< `count` in the order alterations try them: from seed mod count, around.
    static func order(_ count: Int) -> [Int] {
        guard count > 0 else { return [] }
        let start: Int = Int(alterationSeed % UInt64(count))
        var indices: [Int] = []
        for offset in 0..<count { indices.append((start + offset) % count) }
        return indices
    }

    /// The four directions in the order alterations try them (from seed mod 4, around).
    static func directionOrder() -> [CrystalQuarryDirection] {
        let all: [CrystalQuarryDirection] = CrystalQuarryDirection.allCases
        var directions: [CrystalQuarryDirection] = []
        for index in order(all.count) { directions.append(all[index]) }
        return directions
    }

    /// The lattice cells of `level` in the order alterations try them: row-major positions from seed order.
    static func cellOrder(_ level: CrystalQuarryLevel) -> [CrystalQuarryCell] {
        var cells: [CrystalQuarryCell] = []
        for position in order(level.width * level.height) {
            cells.append(CrystalQuarryCell(column: position % level.width, row: position / level.width))
        }
        return cells
    }

    /// The first of `candidates` the level rules accept with a changed fingerprint and every part but the altered one
    /// as stored (the level's own disagreements are exactly the part and the fingerprint); when none is, the first
    /// candidate rebuilt (so the refusal is reported); with no candidate, `level` itself (reported as unchanged).
    static func firstAccepted(_ level: CrystalQuarryLevel,
                              _ candidates: [LevelParts]) throws(CrystalQuarryError) -> CrystalQuarryLevel {
        for parts in candidates {
            guard let copy: CrystalQuarryLevel = try? parts.build(), copy.fingerprint != level.fingerprint else {
                continue
            }
            if levelFailures(copy, stored: level, name: "level").count == 2 { return copy }
        }
        guard let first: LevelParts = candidates.first else { return level }
        return try first.build()
    }

    /// The lattice size altered: one column more, one fewer, one row more, one fewer.
    static func latticeCandidates(_ level: CrystalQuarryLevel) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for delta in [1, -1] {
            var parts: LevelParts = LevelParts(level)
            parts.width += delta
            candidates.append(parts)
        }
        for delta in [1, -1] {
            var parts: LevelParts = LevelParts(level)
            parts.height += delta
            candidates.append(parts)
        }
        return candidates
    }

    /// A chunk seed's cell altered: each seed (from seed order) moved one step (directions from seed order) to a cell
    /// on the lattice holding no seed; then each seed replaced by any free cell (cells from seed order).
    static func seedCandidates(_ level: CrystalQuarryLevel) -> [LevelParts] {
        let base: LevelParts = LevelParts(level)
        var candidates: [LevelParts] = []
        for index in order(level.seeds.count) {
            for direction in directionOrder() {
                let cell: CrystalQuarryCell = level.seeds[index].moved(direction)
                if level.contains(cell) && !level.seeds.contains(cell) {
                    var parts: LevelParts = base
                    parts.seeds[index] = cell
                    candidates.append(parts)
                }
            }
        }
        let cells: [CrystalQuarryCell] = cellOrder(level)
        for index in order(level.seeds.count) {
            for cell in cells where !level.seeds.contains(cell) {
                var parts: LevelParts = base
                parts.seeds[index] = cell
                candidates.append(parts)
            }
        }
        return candidates
    }

    /// The bedrock set altered: each seed index (from seed order) removed when it is bedrock, added otherwise.
    static func bedrockCandidates(_ level: CrystalQuarryLevel) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for index in order(level.seeds.count) {
            var parts: LevelParts = LevelParts(level)
            if let position: Int = parts.bedrock.firstIndex(of: index) {
                parts.bedrock.remove(at: position)
            } else {
                parts.bedrock.append(index)
            }
            candidates.append(parts)
        }
        return candidates
    }

    /// A cleavage plane altered: each plane (from seed order) with its offset one more, then one less; then each plane
    /// turned to every other direction (from seed order) at the same offset.
    static func planeCandidates(_ level: CrystalQuarryLevel) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for index in order(level.planes.count) {
            let plane: CrystalQuarryPlane = level.planes[index]
            for delta in [1, -1] {
                var parts: LevelParts = LevelParts(level)
                parts.planes[index] = CrystalQuarryPlane(direction: plane.direction, offset: plane.offset + delta)
                candidates.append(parts)
            }
        }
        let directions: [CrystalQuarryCleavage] = CrystalQuarryCleavage.allCases
        for index in order(level.planes.count) {
            let plane: CrystalQuarryPlane = level.planes[index]
            for position in order(directions.count) where directions[position] != plane.direction {
                var parts: LevelParts = LevelParts(level)
                parts.planes[index] = CrystalQuarryPlane(direction: directions[position], offset: plane.offset)
                candidates.append(parts)
            }
        }
        return candidates
    }

    /// A node's cell altered: each node (from seed order) moved one step (directions from seed order) to a lattice
    /// cell holding no node; then each node moved to any free cell (cells from seed order).
    static func nodeCellCandidates(_ level: CrystalQuarryLevel) -> [LevelParts] {
        let base: LevelParts = LevelParts(level)
        var occupied: Set<CrystalQuarryCell> = []
        for node in level.nodes { occupied.insert(node.cell) }
        var candidates: [LevelParts] = []
        for index in order(level.nodes.count) {
            let node: CrystalQuarryNode = level.nodes[index]
            for direction in directionOrder() {
                let cell: CrystalQuarryCell = node.cell.moved(direction)
                if level.contains(cell) && !occupied.contains(cell) {
                    var parts: LevelParts = base
                    parts.nodes[index] = CrystalQuarryNode(cell: cell, kind: node.kind)
                    candidates.append(parts)
                }
            }
        }
        let cells: [CrystalQuarryCell] = cellOrder(level)
        for index in order(level.nodes.count) {
            for cell in cells where !occupied.contains(cell) {
                var parts: LevelParts = base
                parts.nodes[index] = CrystalQuarryNode(cell: cell, kind: level.nodes[index].kind)
                candidates.append(parts)
            }
        }
        return candidates
    }

    /// A node's kind altered: each node (from seed order) given every other kind (kinds from seed order).
    static func nodeKindCandidates(_ level: CrystalQuarryLevel) -> [LevelParts] {
        let kinds: [CrystalQuarryNode.Kind] = CrystalQuarryNode.Kind.allCases
        var candidates: [LevelParts] = []
        for index in order(level.nodes.count) {
            let node: CrystalQuarryNode = level.nodes[index]
            for position in order(kinds.count) where kinds[position] != node.kind {
                var parts: LevelParts = LevelParts(level)
                parts.nodes[index] = CrystalQuarryNode(cell: node.cell, kind: kinds[position])
                candidates.append(parts)
            }
        }
        return candidates
    }

    /// A seam's endpoint altered: each seam (from seed order) with its second node replaced by each other node (nodes
    /// from seed order), then its first node likewise; then, for a level whose seams join every pair of nodes (levels
    /// 1 and 41, where any moved endpoint repeats a seam the level rules refuse), each seam (from seed order) removed,
    /// which the checker reports as the seam endpoints differing ("n seams, witness m").
    static func seamEndpointCandidates(_ level: CrystalQuarryLevel) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for index in order(level.seams.count) {
            let seam: CrystalQuarrySeam = level.seams[index]
            for node in order(level.nodes.count) where node != seam.a && node != seam.b {
                var parts: LevelParts = LevelParts(level)
                parts.seams[index] = CrystalQuarrySeam(a: seam.a, b: node, critical: seam.critical)
                candidates.append(parts)
            }
            for node in order(level.nodes.count) where node != seam.a && node != seam.b {
                var parts: LevelParts = LevelParts(level)
                parts.seams[index] = CrystalQuarrySeam(a: node, b: seam.b, critical: seam.critical)
                candidates.append(parts)
            }
        }
        for index in order(level.seams.count) {
            var parts: LevelParts = LevelParts(level)
            parts.seams.remove(at: index)
            candidates.append(parts)
        }
        return candidates
    }

    /// A seam's critical flag altered: each seam (from seed order) with its flag turned over.
    static func seamCriticalCandidates(_ level: CrystalQuarryLevel) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for index in order(level.seams.count) {
            let seam: CrystalQuarrySeam = level.seams[index]
            var parts: LevelParts = LevelParts(level)
            parts.seams[index] = CrystalQuarrySeam(a: seam.a, b: seam.b, critical: !seam.critical)
            candidates.append(parts)
        }
        return candidates
    }

    /// The energy altered: one more, else one less.
    static func energyCandidates(_ level: CrystalQuarryLevel) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for delta in [1, -1] {
            var parts: LevelParts = LevelParts(level)
            parts.energy += delta
            candidates.append(parts)
        }
        return candidates
    }

    /// The action budget altered: one less, else one more.
    static func budgetCandidates(_ level: CrystalQuarryLevel) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for delta in [-1, 1] {
            var parts: LevelParts = LevelParts(level)
            parts.budget += delta
            candidates.append(parts)
        }
        return candidates
    }

    /// The tutorial flag turned over.
    static func tutorialCandidates(_ level: CrystalQuarryLevel) -> [LevelParts] {
        var parts: LevelParts = LevelParts(level)
        parts.tutorial.toggle()
        return [parts]
    }

    /// The level altered at `part` (one of ``levelParts``).
    static func altered(_ level: CrystalQuarryLevel, part: String) throws(CrystalQuarryError) -> CrystalQuarryLevel {
        switch part {
        case "lattice size": return try firstAccepted(level, latticeCandidates(level))
        case "chunk seed": return try firstAccepted(level, seedCandidates(level))
        case "bedrock": return try firstAccepted(level, bedrockCandidates(level))
        case "cleavage plane": return try firstAccepted(level, planeCandidates(level))
        case "node cell": return try firstAccepted(level, nodeCellCandidates(level))
        case "node kind": return try firstAccepted(level, nodeKindCandidates(level))
        case "seam endpoint": return try firstAccepted(level, seamEndpointCandidates(level))
        case "seam critical flag": return try firstAccepted(level, seamCriticalCandidates(level))
        case "energy": return try firstAccepted(level, energyCandidates(level))
        case "action budget": return try firstAccepted(level, budgetCandidates(level))
        default: return try firstAccepted(level, tutorialCandidates(level))
        }
    }

    /// The eleven level parts of clarification Q2, as the checker names them.
    static let levelParts: [String] = ["lattice size", "chunk seed", "bedrock", "cleavage plane", "node cell",
                                       "node kind", "seam endpoint", "seam critical flag", "energy", "action budget",
                                       "tutorial flag"]

    /// The five plan or witness kinds of clarification Q2, as the checker names them.
    static let witnessParts: [String] = ["plan action", "witness action", "per-action fingerprint",
                                         "per-action plan digest", "counterexample plans count"]

    /// The failures of the level alteration of `part`: those of the altered copy, or one failure naming `part` when
    /// the level rules refuse the copy, or one "unchanged" failure when the copy's fingerprint is the stored one.
    static func levelAlterationFailures(part: String, witness: CrystalQuarryWitness,
                                        solution: CrystalQuarrySolution?) -> [String] {
        let name: String = "level \(witness.number)"
        let copy: CrystalQuarryLevel
        do {
            copy = try altered(witness.level, part: part)
        } catch {
            return [failure(name, part, "the level rules refuse the copy: \(error.reasonCode)")]
        }
        if copy.fingerprint == witness.level.fingerprint { return ["\(name): \(part) unchanged"] }
        return failures(level: copy, witness: witness, solution: solution)
    }

    /// `witness` with the given parts replaced (the internal initialiser; nothing is checked).
    static func rebuilt(_ witness: CrystalQuarryWitness, actions: [CrystalQuarryAction]? = nil,
                        digests: [String]? = nil, fingerprints: [String]? = nil,
                        counterexample: CrystalQuarryCounterexample? = nil) -> CrystalQuarryWitness {
        CrystalQuarryWitness(number: witness.number, level: witness.level, actions: actions ?? witness.actions,
                             digests: digests ?? witness.digests, fingerprints: fingerprints ?? witness.fingerprints,
                             report: witness.report, counterexample: counterexample ?? witness.counterexample,
                             difficulty: witness.difficulty, skipped: witness.skipped)
    }

    /// `text` with its first hex character changed.
    static func flipped(_ text: String) -> String {
        let first: Character = text.first ?? "0"
        return (first == "0" ? "1" : "0") + text.dropFirst()
    }

    /// The witness actions with the last planning move altered so the commit no longer wins with them: the moves of
    /// `solution` with the last replaced by the first of the puzzle contract's legal moves at that point (from seed
    /// order, the original move excluded) whose actions (`CrystalQuarrySolver.actions`) replay on a fresh play and do
    /// not win. Nil when every such move still wins.
    static func actionAltered(_ level: CrystalQuarryLevel,
                              _ solution: CrystalQuarrySolution) -> [CrystalQuarryAction]? {
        guard let last: CrystalQuarryMove = solution.moves.last else { return nil }
        let puzzle: CrystalQuarryPuzzle = CrystalQuarryPuzzle(level: level)
        var position: CrystalQuarryPuzzle.Position = puzzle.initialState
        for index in 0..<(solution.moves.count - 1) {
            guard let next: CrystalQuarryPuzzle.Position = puzzle.apply(solution.moves[index], to: position) else {
                return nil
            }
            position = next
        }
        let moves: [CrystalQuarryMove] = puzzle.moves(in: position)
        for index in order(moves.count) where moves[index] != last {
            var altered: [CrystalQuarryMove] = solution.moves
            altered[altered.count - 1] = moves[index]
            let actions: [CrystalQuarryAction] = CrystalQuarrySolver.actions(level, altered)
            guard case .played(let play, _, _) = CrystalQuarryWitness.replay(level, actions: actions) else { continue }
            if play.stage != .won { return actions }
        }
        return nil
    }

    /// The solution with its first move replaced by another legal move from the start (from seed order), its actions
    /// rebuilt from the moves (`CrystalQuarrySolver.actions`).
    static func planAltered(_ solution: CrystalQuarrySolution,
                            level: CrystalQuarryLevel) -> CrystalQuarrySolution? {
        guard let first: CrystalQuarryMove = solution.moves.first else { return nil }
        let puzzle: CrystalQuarryPuzzle = CrystalQuarryPuzzle(level: level)
        let moves: [CrystalQuarryMove] = puzzle.moves(in: puzzle.initialState)
        var replacement: CrystalQuarryMove?
        for index in order(moves.count) where replacement == nil && moves[index] != first {
            replacement = moves[index]
        }
        guard let replacement: CrystalQuarryMove = replacement else { return nil }
        var altered: [CrystalQuarryMove] = solution.moves
        altered[0] = replacement
        return CrystalQuarrySolution(moves: altered, actions: CrystalQuarrySolver.actions(level, altered),
                                     work: solution.work, countsByDepth: solution.countsByDepth,
                                     nearestMissLoss: solution.nearestMissLoss, nearestMiss: solution.nearestMiss,
                                     nearestMissFailure: solution.nearestMissFailure)
    }

    /// Records an issue unless `found`'s first failure names level `number` and `part`, and every failure names level
    /// `number`.
    static func expectNamed(_ found: [String], number: Int, part: String) {
        let message: String = found.first ?? "(none)"
        #expect(message.hasPrefix("level \(number): \(part) differs"),
                "level \(number) alteration \(part): found \"\(message)\"")
        for entry in found {
            #expect(entry.hasPrefix("level \(number): "),
                    "level \(number) alteration \(part): \"\(entry)\" does not name the level")
        }
    }

    /// Checks level `number`: the generated level (`CrystalQuarryExperienceCore.generated(number:)`) equals the
    /// witness's, the solver, run on it at the band's plan length, matches the witness, and the checker finds no
    /// failure; the fresh play of the experience core (`freshPlay(of:)`) starts from the witness's fingerprint after
    /// `begin` (and the tutorial's dismissal on levels 1 … 3).
    static func check(number: Int) throws {
        let entry: CrystalQuarryManifestEntry = CrystalQuarryManifest.entries[number - 1]
        let witness: CrystalQuarryWitness = try witness(number)
        #expect(entry.number == number, "level \(number): manifest entry \(entry.number)")
        #expect(witness.number == number, "level \(number): witness number \(witness.number)")
        let index: Int = CrystalQuarryExperienceCore.certifiedCandidates[number - 1]
        #expect(index == witness.skipped, "level \(number): certified candidate \(index), witness \(witness.skipped)")
        let generated: CrystalQuarryGeneratedLevel = try CrystalQuarryExperienceCore.generated(number: number)
        let level: CrystalQuarryLevel = generated.level
        let parts: [String] = levelFailures(level, stored: witness.level, name: "level \(number)")
        #expect(parts.isEmpty, Comment(rawValue: parts.joined(separator: "; ")))
        #expect(level == witness.level, "level \(number): generated level differs from the witness's")
        #expect(level.fingerprint == witness.level.fingerprint,
                "level \(number): generated fingerprint differs from the witness's")
        #expect(level.tutorial == (number <= 3), "level \(number): tutorial \(level.tutorial)")
        let tutorialCount: Int = level.tutorial ? 1 : 0
        #expect(witness.fingerprints.count == 1 + tutorialCount + witness.actions.count,
                "level \(number): \(witness.fingerprints.count) fingerprints for \(witness.actions.count) actions")
        #expect(witness.digests.count == witness.actions.count,
                "level \(number): \(witness.digests.count) digests for \(witness.actions.count) actions")
        let fresh: CrystalQuarryPlay = try CrystalQuarryExperienceCore.freshPlay(of: level)
        #expect(fresh.stage == .playing, "level \(number): fresh play stage \(fresh.stage.rawValue)")
        if tutorialCount < witness.fingerprints.count {
            #expect(fresh.fingerprint == witness.fingerprints[tutorialCount],
                    "level \(number): fresh play fingerprint differs from the witness's")
        }
        let length: Int = CrystalQuarryBandProfile.band(entry.band).plan
        let solution: CrystalQuarrySolution? = CrystalQuarrySolver.solve(level, maxDepth: length)
        let found: [String] = failures(level: level, witness: witness, solution: solution)
        #expect(found.isEmpty, Comment(rawValue: found.joined(separator: "; ")))
        #expect((solution?.work ?? Int.max) <= CrystalQuarrySolver.workBound,
                "level \(number): solver work above bound")
        guard let solution: CrystalQuarrySolution = solution else { return }
        #expect(solution.length == length, "level \(number): plan length \(solution.length), band length \(length)")
        #expect(solution == generated.solution, "level \(number): the solver's run differs from the certified one")
        #expect(CrystalQuarryDifficulty(level: level, solution: solution) == witness.difficulty,
                "level \(number): difficulty differs")
    }
}

@Suite struct CrystalQuarryRegressionSolverTests {
    /// The levels altered: level 1 (band 1, a tutorial level), level 41 (band 3) and level 81 (band 5).
    static let alteredNumbers: [Int] = [1, 41, 81]

    /// Checks level `index + 1` of group `group` (levels 10·(group − 1) + 1 … 10·group).
    static func check(group: Int, index: Int) throws {
        #expect(index >= 0 && index < 10, "group \(group): index \(index)")
        try CrystalQuarryRegressionSolverCheck.check(number: (group - 1) * 10 + index + 1)
    }

    // MARK: The regression, ten parameterized tests of 10 levels (FR-R02G2408-001; SC-R02G2408-001; Q1)

    /// Levels 1 … 10.
    @Test(arguments: Array(0..<10)) func group01(index: Int) throws { try Self.check(group: 1, index: index) }
    /// Levels 11 … 20.
    @Test(arguments: Array(0..<10)) func group02(index: Int) throws { try Self.check(group: 2, index: index) }
    /// Levels 21 … 30.
    @Test(arguments: Array(0..<10)) func group03(index: Int) throws { try Self.check(group: 3, index: index) }
    /// Levels 31 … 40.
    @Test(arguments: Array(0..<10)) func group04(index: Int) throws { try Self.check(group: 4, index: index) }
    /// Levels 41 … 50.
    @Test(arguments: Array(0..<10)) func group05(index: Int) throws { try Self.check(group: 5, index: index) }
    /// Levels 51 … 60.
    @Test(arguments: Array(0..<10)) func group06(index: Int) throws { try Self.check(group: 6, index: index) }
    /// Levels 61 … 70.
    @Test(arguments: Array(0..<10)) func group07(index: Int) throws { try Self.check(group: 7, index: index) }
    /// Levels 71 … 80.
    @Test(arguments: Array(0..<10)) func group08(index: Int) throws { try Self.check(group: 8, index: index) }
    /// Levels 81 … 90.
    @Test(arguments: Array(0..<10)) func group09(index: Int) throws { try Self.check(group: 9, index: index) }
    /// Levels 91 … 100.
    @Test(arguments: Array(0..<10)) func group10(index: Int) throws { try Self.check(group: 10, index: index) }

    // MARK: Alterations (FR-R02G2408-002; SC-R02G2408-002; clarification Q2)

    /// The unaltered level, witness and plan give no failure, so every failure found below is the alteration's.
    @Test(arguments: alteredNumbers) func theUnalteredInputPasses(number: Int) throws {
        let generated: CrystalQuarryGeneratedLevel = try CrystalQuarryExperienceCore.generated(number: number)
        let witness: CrystalQuarryWitness = try CrystalQuarryRegressionSolverCheck.witness(number)
        let found: [String] = CrystalQuarryRegressionSolverCheck.failures(level: generated.level, witness: witness,
                                                                          solution: generated.solution)
        #expect(found.isEmpty, "level \(number): \(found.joined(separator: "; "))")
    }

    /// Level alterations: the lattice size, a chunk seed's cell, the bedrock set, a cleavage plane, a node's cell, a
    /// node's kind, a seam's endpoint, a seam's critical flag, the energy, the action budget or the tutorial flag, each
    /// rebuilt through the level initialiser and named first. The level is compared first, so the unaltered solution
    /// is passed and no altered level is solved.
    @Test(arguments: alteredNumbers) func levelAlterationsAreNamed(number: Int) throws {
        let generated: CrystalQuarryGeneratedLevel = try CrystalQuarryExperienceCore.generated(number: number)
        let witness: CrystalQuarryWitness = try CrystalQuarryRegressionSolverCheck.witness(number)
        var checked: Int = 0
        for part in CrystalQuarryRegressionSolverCheck.levelParts {
            let found: [String] = CrystalQuarryRegressionSolverCheck.levelAlterationFailures(
                part: part, witness: witness, solution: generated.solution)
            CrystalQuarryRegressionSolverCheck.expectNamed(found, number: number, part: part)
            #expect(!(found.first ?? "").contains("refuse"),
                    "level \(number) alteration \(part): no accepted copy (\(found.first ?? "(none)"))")
            checked += 1
        }
        #expect(checked == 11, "level \(number): \(checked) level alterations, expected 11")
    }

    /// Each level alteration changes exactly its part and keeps every other part: the checker finds the part and the
    /// level fingerprint, nothing else.
    @Test(arguments: alteredNumbers) func theLevelAlterationsTouchOnePart(number: Int) throws {
        let witness: CrystalQuarryWitness = try CrystalQuarryRegressionSolverCheck.witness(number)
        let stored: CrystalQuarryLevel = witness.level
        for part in CrystalQuarryRegressionSolverCheck.levelParts {
            let copy: CrystalQuarryLevel = try CrystalQuarryRegressionSolverCheck.altered(stored, part: part)
            let differing: [String] = CrystalQuarryRegressionSolverCheck.levelFailures(copy, stored: stored,
                                                                                     name: "level \(number)")
            #expect(differing.count == 2, "level \(number) alteration \(part): \(differing.joined(separator: "; "))")
            #expect((differing.first ?? "").hasPrefix("level \(number): \(part) differs"),
                    "level \(number) alteration \(part): \(differing.first ?? "(none)")")
            #expect(differing.last == "level \(number): level fingerprint differs",
                    "level \(number) alteration \(part): \(differing.last ?? "(none)")")
        }
    }

    /// The plan alteration: the solver's plan with its first move replaced by another legal move.
    @Test(arguments: alteredNumbers) func planActionAlterationIsNamed(number: Int) throws {
        let generated: CrystalQuarryGeneratedLevel = try CrystalQuarryExperienceCore.generated(number: number)
        let witness: CrystalQuarryWitness = try CrystalQuarryRegressionSolverCheck.witness(number)
        let copy: CrystalQuarrySolution? = CrystalQuarryRegressionSolverCheck.planAltered(generated.solution,
                                                                                         level: generated.level)
        #expect(copy != nil, "level \(number): the plan has no move to alter")
        guard let copy: CrystalQuarrySolution = copy else { return }
        #expect(copy.actions != generated.solution.actions, "level \(number): plan unchanged")
        let found: [String] = CrystalQuarryRegressionSolverCheck.failures(level: generated.level, witness: witness,
                                                                          solution: copy)
        CrystalQuarryRegressionSolverCheck.expectNamed(found, number: number, part: "plan action")
    }

    /// Witness alterations: an action the commit does not win with, a per-action fingerprint, a per-action plan digest
    /// and the counterexample's plans count.
    @Test(arguments: alteredNumbers) func witnessAlterationsAreNamed(number: Int) throws {
        let generated: CrystalQuarryGeneratedLevel = try CrystalQuarryExperienceCore.generated(number: number)
        let level: CrystalQuarryLevel = generated.level
        let witness: CrystalQuarryWitness = try CrystalQuarryRegressionSolverCheck.witness(number)
        var parts: [String] = []
        var copies: [CrystalQuarryWitness] = []

        let actions: [CrystalQuarryAction]? = CrystalQuarryRegressionSolverCheck.actionAltered(level,
                                                                                              generated.solution)
        #expect(actions != nil, "level \(number): every altered last move still wins")
        if let actions: [CrystalQuarryAction] = actions {
            parts.append("witness action")
            copies.append(CrystalQuarryRegressionSolverCheck.rebuilt(witness, actions: actions))
        }

        var fingerprints: [String] = witness.fingerprints
        let fingerprintIndex: Int = fingerprints.count / 2
        fingerprints[fingerprintIndex] = CrystalQuarryRegressionSolverCheck.flipped(fingerprints[fingerprintIndex])
        parts.append("per-action fingerprint")
        copies.append(CrystalQuarryRegressionSolverCheck.rebuilt(witness, fingerprints: fingerprints))

        var digests: [String] = witness.digests
        let digestIndex: Int = digests.count / 2
        digests[digestIndex] = CrystalQuarryRegressionSolverCheck.flipped(digests[digestIndex])
        parts.append("per-action plan digest")
        copies.append(CrystalQuarryRegressionSolverCheck.rebuilt(witness, digests: digests))

        let stored: CrystalQuarryCounterexample = witness.counterexample
        let counterexample: CrystalQuarryCounterexample = CrystalQuarryCounterexample(
            depth: stored.depth, plans: stored.plans + 1, nearestMiss: stored.nearestMiss, plan: stored.plan,
            failure: stored.failure, failureWords: stored.failureWords)
        parts.append("counterexample plans count")
        copies.append(CrystalQuarryRegressionSolverCheck.rebuilt(witness, counterexample: counterexample))

        #expect(copies.count == 4)
        for position in 0..<copies.count {
            let part: String = parts[position]
            let copy: CrystalQuarryWitness = copies[position]
            #expect(copy != witness, "level \(number) alteration \(part): unchanged")
            let found: [String] = CrystalQuarryRegressionSolverCheck.failures(level: level, witness: copy,
                                                                              solution: generated.solution)
            CrystalQuarryRegressionSolverCheck.expectNamed(found, number: number, part: part)
        }
    }

    /// The alteration kinds of clarification Q2: the eleven level parts and the five plan or witness kinds, sixteen,
    /// each named once.
    @Test func everyAlterationKindIsNamed() {
        let levelParts: [String] = CrystalQuarryRegressionSolverCheck.levelParts
        let witnessParts: [String] = CrystalQuarryRegressionSolverCheck.witnessParts
        #expect(levelParts.count == 11, "\(levelParts.count) level parts")
        #expect(witnessParts.count == 5, "\(witnessParts.count) plan or witness kinds")
        let all: [String] = levelParts + witnessParts
        #expect(all.count == 16, "\(all.count) alteration kinds")
        #expect(Set(all).count == all.count, "an alteration kind is named twice")
    }
}
