// MyceliumArchitectRegressionSolverTests — feature 518 (R02-G22-08) T-R02G2208-002 (FR-R02G2208-001, 002;
// SC-R02G2208-001, 002; clarifications Q1, Q2; research R1, R2, R3, R8, R9). The solver regression of all 100 certified
// levels in ten parameterized tests of 10 levels each (research R8): the generated level
// (`MyceliumArchitectExperienceCore.generated(number:)`) equals the level of its witness file in
// docs/games/mycelium-architect/levels (part by part and by fingerprint, research R2); the witness's actions (the
// nutrients, blockers and seeds of the plan, then `run`) replay on a fresh play (begun, the tutorial dismissed on
// levels 1 … 3) to a win on exactly the final run and not before (no proper prefix of the arrangement actions followed
// by `run` wins), within the budget, with exactly its fingerprints (after `begin`, after `dismissTutorial` on levels
// 1 … 3, then one per action), its per-action state digests (`MyceliumArchitectWitness.digest(arrangement:spent:)`)
// and its terminal report (research R3); `MyceliumArchitectSolver.solve` at the band's plan length
// (`MyceliumArchitectBandProfile.band(_:).plan`) returns exactly the witness's actions with `countsByDepth[length − 1]`
// (the arrangements judged at the depth below the plan) equal to the counterexample's `arrangements`,
// `nearestMissLoss` and `nearestMiss` equal to its `nearestMiss` and `arrangement`, and `work` at most
// `MyceliumArchitectSolver.workBound` (20,000; counted, never timed) and equal to the witness difficulty's (research
// R1).
// The certified level comes from the experience core (one solver run, cached per process) and the regression runs the
// solver once more itself, so each level is solved twice; the largest catalog work is 2,219 (level 92). Witness files
// are read with the plain decoder (the level re-checked by its own rules; `verify()` is not run, the regression does
// the checking itself).
//
// The alterations (clarification Q2, research R9): sixteen kinds, each applied to a copy of level 1 (band 1, tutorial),
// 41 (band 3) or 81 (band 5) and each detected by the pure checker `MyceliumArchitectRegressionSolverCheck.failures`,
// which returns every failure as a string naming the level and the part ("level 41: rock cell differs (…)"): a
// terminal's cell, a toxin cell, a rock cell, a fixed nutrient, a placement site, the root's cell, the growth strength
// or reach, the curvature or obstacle penalty, the pulses, the nutrient budget, the weight limit, the action budget,
// the seed limit or a starting seed (each rebuilt through the level initialiser, the first copy of a fixed candidate
// list the level rules accept and whose fingerprint changes; a refused construction is itself a failure naming the
// part); a plan action; a witness action (one the run does not win with), a per-action fingerprint or a per-action
// digest; the counterexample's arrangements count. Cells (a feature moved one step to a free neighbour, else a free
// cell added) and values are chosen from the fixed seed 2_518 by one integer rule: indices are tried from seed mod
// count, around (no random source). The unaltered input gives no failure. Explicit types, plain loops (no nested
// closure literals; CI type-check rule), short runs. Modelled on BinaryGardensRegressionSolverTests (feature 508).
import Foundation
@testable import MyceliumArchitectCore
import Testing

/// The helpers of the solver regression: witness files, the pure checker and the alteration builders.
private enum MyceliumArchitectRegressionSolverCheck {
    /// The repository's witness directory, found from this file (five levels up: CoreTests, MyceliumArchitect, the
    /// package, Packages).
    static let witnessDirectory: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("docs/games/mycelium-architect/levels", isDirectory: true)

    /// The seed that fixes which feature, direction, cell and value an alteration touches first.
    static let alterationSeed: UInt64 = 2_518

    /// The stored witness of manifest number `number`, read with the plain decoder.
    static func witness(_ number: Int) throws -> MyceliumArchitectWitness {
        let name: String = String(format: "%03d.witness.json", number)
        let data: Data = try Data(contentsOf: witnessDirectory.appendingPathComponent(name))
        return try JSONDecoder().decode(MyceliumArchitectWitness.self, from: data)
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
    static func cellsText(_ cells: [MyceliumArchitectCell]) -> String {
        if cells.isEmpty { return "none" }
        var words: [String] = []
        for cell in cells { words.append(cell.words) }
        return words.joined(separator: ", ")
    }

    /// Directions in words: "north, east", or "none".
    static func directionsText(_ directions: [MyceliumArchitectDirection]) -> String {
        if directions.isEmpty { return "none" }
        var words: [String] = []
        for direction in directions { words.append(direction.words) }
        return words.joined(separator: ", ")
    }

    /// The failure of the cell list `part` when `cells` and `stored` differ (count or first differing cell), else nil.
    static func cellListFailure(_ cells: [MyceliumArchitectCell], stored: [MyceliumArchitectCell], name: String,
                                part: String) -> String? {
        if cells == stored { return nil }
        if cells.count != stored.count {
            return failure(name, part, "\(cells.count) cells (\(cellsText(cells))), witness \(stored.count) "
                               + "(\(cellsText(stored)))")
        }
        let index: Int = firstDifference(cells, stored)
        return failure(name, part, "cell \(index + 1): \(cells[index].words), witness \(stored[index].words)")
    }

    /// Every disagreement of `level` with the stored level, each naming the level and the part (research R2: the id,
    /// seed and difficulty, the board size, the root, the terminals, rocks, toxins and fixed nutrients, the strength
    /// and reach, the penalties, the placement limits, the seed limit and starting seeds, the pulses, the nutrient
    /// budget, the weight limit, the action budget, the tutorial, the placement sites and the fingerprint).
    static func levelFailures(_ level: MyceliumArchitectLevel, stored: MyceliumArchitectLevel,
                              name: String) -> [String] {
        var found: [String] = []
        if level.id != stored.id { found.append(failure(name, "id", "\(level.id), witness \(stored.id)")) }
        if level.seed != stored.seed { found.append(failure(name, "seed")) }
        if level.difficulty != stored.difficulty {
            found.append(failure(name, "difficulty", "\(level.difficulty), witness \(stored.difficulty)"))
        }
        if level.width != stored.width || level.height != stored.height {
            found.append(failure(name, "board size", "\(level.width) × \(level.height), witness \(stored.width) × "
                                    + "\(stored.height)"))
        }
        if level.root != stored.root {
            found.append(failure(name, "root cell", "\(level.root.words), witness \(stored.root.words)"))
        }
        if let text: String = cellListFailure(level.terminals, stored: stored.terminals, name: name,
                                              part: "terminal cell") { found.append(text) }
        if let text: String = cellListFailure(level.rocks, stored: stored.rocks, name: name, part: "rock cell") {
            found.append(text)
        }
        if let text: String = cellListFailure(level.toxins, stored: stored.toxins, name: name, part: "toxin cell") {
            found.append(text)
        }
        if let text: String = cellListFailure(level.fixedNutrients, stored: stored.fixedNutrients, name: name,
                                              part: "fixed nutrient") { found.append(text) }
        if level.strength != stored.strength || level.reach != stored.reach {
            found.append(failure(name, "growth strength or reach", "strength \(level.strength), reach "
                                    + "\(level.reach), witness strength \(stored.strength), reach \(stored.reach)"))
        }
        if level.curvature != stored.curvature || level.obstacle != stored.obstacle {
            found.append(failure(name, "curvature or obstacle penalty", "curvature \(level.curvature), obstacle "
                                    + "\(level.obstacle), witness curvature \(stored.curvature), obstacle "
                                    + "\(stored.obstacle)"))
        }
        if level.maxNutrients != stored.maxNutrients || level.maxBlockers != stored.maxBlockers {
            found.append(failure(name, "placement limit", "nutrients \(level.maxNutrients), blockers "
                                    + "\(level.maxBlockers), witness \(stored.maxNutrients), \(stored.maxBlockers)"))
        }
        if level.maxSeeds != stored.maxSeeds || level.startSeeds != stored.startSeeds {
            found.append(failure(name, "seed limit or starting seed", "limit \(level.maxSeeds), starting "
                                    + "\(directionsText(level.startSeeds)), witness limit \(stored.maxSeeds), "
                                    + "starting \(directionsText(stored.startSeeds))"))
        }
        if level.pulses != stored.pulses {
            found.append(failure(name, "pulses", "\(level.pulses), witness \(stored.pulses)"))
        }
        if level.nutrientBudget != stored.nutrientBudget {
            found.append(failure(name, "nutrient budget", "\(level.nutrientBudget), witness \(stored.nutrientBudget)"))
        }
        if level.weightLimit != stored.weightLimit {
            found.append(failure(name, "weight limit", "\(level.weightLimit), witness \(stored.weightLimit)"))
        }
        if level.budget != stored.budget {
            found.append(failure(name, "action budget", "\(level.budget), witness \(stored.budget)"))
        }
        if level.tutorial != stored.tutorial { found.append(failure(name, "tutorial")) }
        let sites: [MyceliumArchitectCell] = level.sites ?? []
        let storedSites: [MyceliumArchitectCell] = stored.sites ?? []
        if (level.sites == nil) != (stored.sites == nil) {
            found.append(failure(name, "placement site", "declared \(level.sites != nil), witness "
                                    + "\(stored.sites != nil)"))
        } else if let text: String = cellListFailure(sites, stored: storedSites, name: name,
                                                     part: "placement site") {
            found.append(text)
        }
        if level.fingerprint != stored.fingerprint { found.append(failure(name, "level fingerprint")) }
        return found
    }

    /// The arrangement actions of `actions` (every action but a final `run`).
    static func changes(_ actions: [MyceliumArchitectAction]) -> [MyceliumArchitectAction] {
        actions.last == .run ? Array(actions.dropLast()) : actions
    }

    /// An action in words for messages.
    static func actionText(_ action: MyceliumArchitectAction) -> String {
        switch action {
        case .nutrient(let cell): return "nutrient at \(cell.words)"
        case .blocker(let cell): return "blocker at \(cell.words)"
        case .clear(let cell): return "clear \(cell.words)"
        case .seed(let direction): return "seed \(direction.words)"
        case .unseed(let direction): return "unseed \(direction.words)"
        case .run: return "run"
        }
    }

    /// Every failure of `level`, its stored `witness` and the solver's `solution` for `level`, each a string naming the
    /// level and the part; empty when the level equals the witness's level, the witness's actions replay on a fresh
    /// play to a win on exactly the final run and not before within the budget with exactly its fingerprints, digests
    /// and report, and the solution's actions are the witness's with `countsByDepth[length − 1]` the counterexample's
    /// arrangements, `nearestMissLoss` and `nearestMiss` the counterexample's nearest miss and arrangement, and work at
    /// most `MyceliumArchitectSolver.workBound` and equal to the witness difficulty's. The level parts come first, then
    /// the witness's actions, digests and fingerprints, then the counterexample and the solution, so an altered part is
    /// the first failure. A replay the play refuses is a failure, never a crash. Pure.
    static func failures(level: MyceliumArchitectLevel, witness: MyceliumArchitectWitness,
                         solution: MyceliumArchitectSolution?) -> [String] {
        let name: String = "level \(witness.number)"
        var found: [String] = levelFailures(level, stored: witness.level, name: name)
        let witnessChanges: [MyceliumArchitectAction] = changes(witness.actions)

        // The witness's actions: at least one arrangement action of the witness shape, then exactly one run last.
        if witness.actions.count < 2 { found.append(failure(name, "witness action", "\(witness.actions.count)")) }
        if witness.actions.last != .run {
            found.append(failure(name, "witness action", "the last is not the run"))
        }
        for index in 0..<witnessChanges.count where !MyceliumArchitectWitness.isShaped(witnessChanges[index]) {
            found.append(failure(name, "witness action", "action \(index + 1): \(actionText(witnessChanges[index]))"))
        }

        // Not before: no proper prefix of the arrangement actions followed by the run wins.
        for count in 0..<witnessChanges.count {
            let prefix: [MyceliumArchitectAction] = Array(witnessChanges.prefix(count)) + [.run]
            if MyceliumArchitectGenerator.replayWins(level, prefix) {
                found.append(failure(name, "witness action", "the run wins after \(count) actions"))
            }
        }

        // The replay on a fresh play: a win on exactly the final run, within the budget.
        switch MyceliumArchitectWitness.replay(level, actions: witness.actions) {
        case .refused(let error):
            found.append(failure(name, "witness action", "replay refused (\(error.reasonCode))"))
        case .played(let play, let fingerprints, let digests):
            if play.stage != .won {
                found.append(failure(name, "witness action", "replay does not win (stage \(play.stage.rawValue))"))
            }
            let spent: Int = play.actionsSpent
            if spent != witnessChanges.count || spent > level.budget {
                found.append(failure(name, "action budget", "spent \(spent) of \(level.budget)"))
            }
            if digests != witness.digests {
                found.append(failure(name, "per-action digest",
                                     "digest \(firstDifference(digests, witness.digests) + 1)"))
            }
            if fingerprints != witness.fingerprints {
                found.append(failure(name, "per-action fingerprint",
                                     "fingerprint \(firstDifference(fingerprints, witness.fingerprints) + 1)"))
            }
            if play.stage == .won {
                let report: MyceliumArchitectWitnessReport = MyceliumArchitectWitnessReport(level: level,
                                                                                            report: play.report)
                if report != witness.report {
                    found.append(failure(name, "report", "outcome \(report.outcome), weight \(report.totalWeight), "
                                            + "witness outcome \(witness.report.outcome), weight "
                                            + "\(witness.report.totalWeight)"))
                }
            }
        }

        // The counterexample: one action below the witness's plan, its nearest miss failing as stored.
        let counterexample: MyceliumArchitectCounterexample = witness.counterexample
        if counterexample.depth != witnessChanges.count - 1 {
            found.append(failure(name, "counterexample depth",
                                 "\(counterexample.depth), witness actions \(witnessChanges.count)"))
        }
        let miss: MyceliumArchitectReport = MyceliumArchitectGrowth.report(level,
                                                                           arrangement: counterexample.arrangement)
        if miss.failure != counterexample.failure {
            found.append(failure(name, "counterexample failure", "the nearest miss fails otherwise"))
        } else if level.failureDescription(counterexample.failure) != counterexample.failureWords {
            found.append(failure(name, "counterexample failure", "the words differ"))
        }

        // The solver: exactly the witness's actions, the counterexample's arrangements, nearest miss and its
        // arrangement, work within the bound and equal to the witness difficulty's.
        guard let solution: MyceliumArchitectSolution = solution else {
            found.append(failure(name, "plan action", "the solver finds no plan"))
            return found
        }
        if solution.actions != witness.actions {
            let action: Int = firstDifference(solution.actions, witness.actions) + 1
            found.append(failure(name, "plan action", "action \(action) of \(solution.length), witness "
                                    + "\(witnessChanges.count)"))
        }
        let length: Int = solution.length
        if length < 1 || solution.countsByDepth.count != length {
            found.append(failure(name, "plan arrangements by depth",
                                 "\(solution.countsByDepth.count) depths, length \(length)"))
        } else if solution.countsByDepth[length - 1] != counterexample.arrangements {
            found.append(failure(name, "counterexample arrangements count",
                                 "\(counterexample.arrangements), solver \(solution.countsByDepth[length - 1])"))
        }
        if length - 1 != counterexample.depth {
            found.append(failure(name, "counterexample depth", "\(counterexample.depth), solver \(length - 1)"))
        }
        if solution.nearestMissLoss != counterexample.nearestMiss {
            found.append(failure(name, "counterexample nearest miss",
                                 "\(counterexample.nearestMiss), solver \(solution.nearestMissLoss)"))
        }
        if solution.nearestMiss != counterexample.arrangement {
            found.append(failure(name, "counterexample arrangement",
                                 "the solver's nearest miss is another arrangement"))
        }
        if solution.nearestMissFailure != counterexample.failure {
            found.append(failure(name, "counterexample failure", "the solver's nearest miss fails otherwise"))
        }
        var searched: Int = 0
        for count in solution.countsByDepth { searched += count }
        if searched != witness.difficulty.searchedBelow {
            found.append(failure(name, "arrangements searched",
                                 "solver \(searched), witness \(witness.difficulty.searchedBelow)"))
        }
        if solution.work > MyceliumArchitectSolver.workBound {
            found.append(failure(name, "solver work", "\(solution.work) exceeds \(MyceliumArchitectSolver.workBound)"))
        }
        if solution.work != witness.difficulty.work {
            found.append(failure(name, "solver work", "\(solution.work), witness \(witness.difficulty.work)"))
        }
        return found
    }

    // MARK: Alteration builders

    /// The editable parts of a level, rebuilt through the level initialiser by ``build()``.
    struct LevelParts {
        /// The level the parts came from (id, seed, difficulty, board size, placement limits and tutorial are kept).
        let source: MyceliumArchitectLevel
        /// The root cell.
        var root: MyceliumArchitectCell
        /// The terminals, in their numbered order.
        var terminals: [MyceliumArchitectCell]
        /// The rocks.
        var rocks: [MyceliumArchitectCell]
        /// The toxins.
        var toxins: [MyceliumArchitectCell]
        /// The fixed nutrients.
        var fixedNutrients: [MyceliumArchitectCell]
        /// The placement sites (nil: placements anywhere).
        var sites: [MyceliumArchitectCell]?
        /// The nutrient strength.
        var strength: Int
        /// The nutrient reach.
        var reach: Int
        /// The curvature penalty.
        var curvature: Int
        /// The obstacle penalty.
        var obstacle: Int
        /// The seed limit.
        var maxSeeds: Int
        /// The starting seeds.
        var startSeeds: [MyceliumArchitectDirection]
        /// The growth pulses.
        var pulses: Int
        /// The nutrient budget.
        var nutrientBudget: Int
        /// The weight limit.
        var weightLimit: Int
        /// The action budget.
        var budget: Int

        /// The parts of `level`, unchanged.
        init(_ level: MyceliumArchitectLevel) {
            source = level
            root = level.root
            terminals = level.terminals
            rocks = level.rocks
            toxins = level.toxins
            fixedNutrients = level.fixedNutrients
            sites = level.sites
            strength = level.strength
            reach = level.reach
            curvature = level.curvature
            obstacle = level.obstacle
            maxSeeds = level.maxSeeds
            startSeeds = level.startSeeds
            pulses = level.pulses
            nutrientBudget = level.nutrientBudget
            weightLimit = level.weightLimit
            budget = level.budget
        }

        /// The level of these parts, checked by the level rules (the "already won" rule included).
        func build() throws -> MyceliumArchitectLevel {
            try MyceliumArchitectLevel(id: source.id, seed: source.seed, difficulty: source.difficulty,
                                       width: source.width, height: source.height, root: root, terminals: terminals,
                                       rocks: rocks, toxins: toxins, fixedNutrients: fixedNutrients,
                                       strength: strength, reach: reach, curvature: curvature, obstacle: obstacle,
                                       maxNutrients: source.maxNutrients, maxBlockers: source.maxBlockers,
                                       maxSeeds: maxSeeds, startSeeds: startSeeds, pulses: pulses,
                                       nutrientBudget: nutrientBudget, weightLimit: weightLimit, budget: budget,
                                       tutorial: source.tutorial, sites: sites)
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

    /// The eight directions in the order alterations try them (from seed mod 8, around).
    static func directionOrder() -> [MyceliumArchitectDirection] {
        let all: [MyceliumArchitectDirection] = MyceliumArchitectDirection.allCases
        var directions: [MyceliumArchitectDirection] = []
        for index in order(all.count) { directions.append(all[index]) }
        return directions
    }

    /// The first of `candidates` the level rules accept with a changed fingerprint; when none is, the first candidate
    /// rebuilt (so the refusal is reported); with no candidate, `level` itself (reported as unchanged).
    static func firstAccepted(_ level: MyceliumArchitectLevel,
                              _ candidates: [LevelParts]) throws -> MyceliumArchitectLevel {
        for parts in candidates {
            if let copy: MyceliumArchitectLevel = try? parts.build(), copy.fingerprint != level.fingerprint {
                return copy
            }
        }
        guard let first: LevelParts = candidates.first else { return level }
        return try first.build()
    }

    /// The cell features an alteration may move: one of the five cell lists, or the root.
    enum CellPart {
        /// The terminals.
        case terminal
        /// The toxins.
        case toxin
        /// The rocks.
        case rock
        /// The fixed nutrients.
        case fixedNutrient
        /// The placement sites.
        case site
        /// The root (a single cell; never added).
        case root
    }

    /// The cells of `part` in `parts`.
    static func cells(_ parts: LevelParts, _ part: CellPart) -> [MyceliumArchitectCell] {
        switch part {
        case .terminal: return parts.terminals
        case .toxin: return parts.toxins
        case .rock: return parts.rocks
        case .fixedNutrient: return parts.fixedNutrients
        case .site: return parts.sites ?? []
        case .root: return [parts.root]
        }
    }

    /// `parts` with cell `index` of `part` set to `cell` (appended when `index` is the list's count).
    static func setting(_ parts: LevelParts, _ part: CellPart, index: Int,
                        cell: MyceliumArchitectCell) -> LevelParts {
        var copy: LevelParts = parts
        var list: [MyceliumArchitectCell] = cells(parts, part)
        if index < list.count { list[index] = cell } else { list.append(cell) }
        switch part {
        case .terminal: copy.terminals = list
        case .toxin: copy.toxins = list
        case .rock: copy.rocks = list
        case .fixedNutrient: copy.fixedNutrients = list
        case .site: copy.sites = list
        case .root: copy.root = list[0]
        }
        return copy
    }

    /// Whether `cell` is free on `level`: on the board, empty (not the root, a terminal, rock, toxin or fixed
    /// nutrient) and not a placement site.
    static func isFree(_ cell: MyceliumArchitectCell, on level: MyceliumArchitectLevel) -> Bool {
        let nothing: MyceliumArchitectArrangement = MyceliumArchitectArrangement(nutrients: [], blockers: [],
                                                                                 seeds: [])
        return level.isEmpty(cell, in: nothing) && !(level.sites ?? []).contains(cell)
    }

    /// The candidates that alter a cell of `part`: each cell (from seed order) moved one step (directions from seed
    /// order) to a free neighbour; then, for a list, a free cell added (board cells in row-major order from seed
    /// order), so a level without a toxin or rock still gets one.
    static func cellCandidates(_ level: MyceliumArchitectLevel, _ part: CellPart) -> [LevelParts] {
        let parts: LevelParts = LevelParts(level)
        let list: [MyceliumArchitectCell] = cells(parts, part)
        let directions: [MyceliumArchitectDirection] = directionOrder()
        var candidates: [LevelParts] = []
        for index in order(list.count) {
            for direction in directions {
                let neighbour: MyceliumArchitectCell = list[index].moved(direction)
                if isFree(neighbour, on: level) {
                    candidates.append(setting(parts, part, index: index, cell: neighbour))
                }
            }
        }
        if part != .root {
            let total: Int = level.width * level.height
            for position in order(total) {
                let cell: MyceliumArchitectCell = MyceliumArchitectCell(column: position % level.width,
                                                                        row: position / level.width)
                if isFree(cell, on: level) {
                    candidates.append(setting(parts, part, index: list.count, cell: cell))
                }
            }
        }
        return candidates
    }

    /// The growth strength or reach altered: strength one more or one less, else reach one more or one less.
    static func growthAltered(_ level: MyceliumArchitectLevel) throws -> MyceliumArchitectLevel {
        var candidates: [LevelParts] = []
        for delta in [1, -1] {
            var parts: LevelParts = LevelParts(level)
            parts.strength = level.strength + delta
            candidates.append(parts)
        }
        for delta in [1, -1] {
            var parts: LevelParts = LevelParts(level)
            parts.reach = level.reach + delta
            candidates.append(parts)
        }
        return try firstAccepted(level, candidates)
    }

    /// The curvature or obstacle penalty altered: curvature one more or one less, else obstacle one more or one less.
    static func penaltyAltered(_ level: MyceliumArchitectLevel) throws -> MyceliumArchitectLevel {
        var candidates: [LevelParts] = []
        for delta in [1, -1] {
            var parts: LevelParts = LevelParts(level)
            parts.curvature = level.curvature + delta
            candidates.append(parts)
        }
        for delta in [1, -1] {
            var parts: LevelParts = LevelParts(level)
            parts.obstacle = level.obstacle + delta
            candidates.append(parts)
        }
        return try firstAccepted(level, candidates)
    }

    /// The pulses altered: one less, else one more.
    static func pulsesAltered(_ level: MyceliumArchitectLevel) throws -> MyceliumArchitectLevel {
        var candidates: [LevelParts] = []
        for delta in [-1, 1] {
            var parts: LevelParts = LevelParts(level)
            parts.pulses = level.pulses + delta
            candidates.append(parts)
        }
        return try firstAccepted(level, candidates)
    }

    /// The nutrient budget altered: one more, else one less (never below the weight limit).
    static func nutrientBudgetAltered(_ level: MyceliumArchitectLevel) throws -> MyceliumArchitectLevel {
        var candidates: [LevelParts] = []
        for delta in [1, -1] {
            var parts: LevelParts = LevelParts(level)
            parts.nutrientBudget = level.nutrientBudget + delta
            candidates.append(parts)
        }
        return try firstAccepted(level, candidates)
    }

    /// The weight limit altered: one less, else one more (never above the nutrient budget).
    static func weightLimitAltered(_ level: MyceliumArchitectLevel) throws -> MyceliumArchitectLevel {
        var candidates: [LevelParts] = []
        for delta in [-1, 1] {
            var parts: LevelParts = LevelParts(level)
            parts.weightLimit = level.weightLimit + delta
            candidates.append(parts)
        }
        return try firstAccepted(level, candidates)
    }

    /// The action budget altered: one less, or one more at the lower end.
    static func actionBudgetAltered(_ level: MyceliumArchitectLevel) throws -> MyceliumArchitectLevel {
        var candidates: [LevelParts] = []
        for delta in [-1, 1] {
            var parts: LevelParts = LevelParts(level)
            parts.budget = level.budget + delta
            candidates.append(parts)
        }
        return try firstAccepted(level, candidates)
    }

    /// The seed limit or a starting seed altered: the limit one more or one less, else one more starting seed (the
    /// directions from seed order that are not already starting seeds).
    static func seedsAltered(_ level: MyceliumArchitectLevel) throws -> MyceliumArchitectLevel {
        var candidates: [LevelParts] = []
        for delta in [1, -1] {
            var parts: LevelParts = LevelParts(level)
            parts.maxSeeds = level.maxSeeds + delta
            candidates.append(parts)
        }
        for direction in directionOrder() where !level.startSeeds.contains(direction) {
            var parts: LevelParts = LevelParts(level)
            parts.startSeeds = level.startSeeds + [direction]
            candidates.append(parts)
        }
        return try firstAccepted(level, candidates)
    }

    /// The level altered at `part` (one of ``levelParts``).
    static func altered(_ level: MyceliumArchitectLevel, part: String) throws -> MyceliumArchitectLevel {
        switch part {
        case "terminal cell": return try firstAccepted(level, cellCandidates(level, .terminal))
        case "toxin cell": return try firstAccepted(level, cellCandidates(level, .toxin))
        case "rock cell": return try firstAccepted(level, cellCandidates(level, .rock))
        case "fixed nutrient": return try firstAccepted(level, cellCandidates(level, .fixedNutrient))
        case "placement site": return try firstAccepted(level, cellCandidates(level, .site))
        case "root cell": return try firstAccepted(level, cellCandidates(level, .root))
        case "growth strength or reach": return try growthAltered(level)
        case "curvature or obstacle penalty": return try penaltyAltered(level)
        case "pulses": return try pulsesAltered(level)
        case "nutrient budget": return try nutrientBudgetAltered(level)
        case "weight limit": return try weightLimitAltered(level)
        case "action budget": return try actionBudgetAltered(level)
        default: return try seedsAltered(level)
        }
    }

    /// The thirteen level parts of clarification Q2, as the checker names them.
    static let levelParts: [String] = ["terminal cell", "toxin cell", "rock cell", "fixed nutrient", "placement site",
                                       "root cell", "growth strength or reach", "curvature or obstacle penalty",
                                       "pulses", "nutrient budget", "weight limit", "action budget",
                                       "seed limit or starting seed"]

    /// The failures of the level alteration of `part`: those of the altered copy, or one failure naming `part` when
    /// the level rules refuse the copy, or one "unchanged" failure when the copy's fingerprint is the stored one.
    static func levelAlterationFailures(part: String, witness: MyceliumArchitectWitness,
                                        solution: MyceliumArchitectSolution?) -> [String] {
        let name: String = "level \(witness.number)"
        let copy: MyceliumArchitectLevel
        do {
            copy = try altered(witness.level, part: part)
        } catch {
            return [failure(name, part, "the level rules refuse the copy: \(error)")]
        }
        if copy.fingerprint == witness.level.fingerprint { return ["\(name): \(part) unchanged"] }
        return failures(level: copy, witness: witness, solution: solution)
    }

    /// `witness` with the given parts replaced (the internal initialiser; nothing is checked).
    static func rebuilt(_ witness: MyceliumArchitectWitness, actions: [MyceliumArchitectAction]? = nil,
                        digests: [String]? = nil, fingerprints: [String]? = nil,
                        counterexample: MyceliumArchitectCounterexample? = nil) -> MyceliumArchitectWitness {
        MyceliumArchitectWitness(number: witness.number, level: witness.level, actions: actions ?? witness.actions,
                                 digests: digests ?? witness.digests,
                                 fingerprints: fingerprints ?? witness.fingerprints, report: witness.report,
                                 counterexample: counterexample ?? witness.counterexample,
                                 difficulty: witness.difficulty, skipped: witness.skipped)
    }

    /// `text` with its first hex character changed.
    static func flipped(_ text: String) -> String {
        let first: Character = text.first ?? "0"
        return (first == "0" ? "1" : "0") + text.dropFirst()
    }

    /// The position before the last of `changes` on `level`: the start with every earlier change applied (nil when
    /// the rules refuse one).
    static func positionBeforeLast(_ level: MyceliumArchitectLevel,
                                   _ changes: [MyceliumArchitectAction]) -> MyceliumArchitectPuzzle.Position? {
        let rules: MyceliumArchitectPuzzle = MyceliumArchitectPuzzle(level: level)
        var position: MyceliumArchitectPuzzle.Position = rules.initialState
        for index in 0..<max(0, changes.count - 1) {
            guard let next: MyceliumArchitectPuzzle.Position = rules.apply(changes[index], to: position) else {
                return nil
            }
            position = next
        }
        return position
    }

    /// The witness actions with the last arrangement action altered so the run no longer wins with them: the first of
    /// the puzzle contract's legal nutrient, blocker and seed moves at that point (from seed order, the original action
    /// excluded) that the run does not win with, the run kept last. Nil when every such move still wins.
    static func actionAltered(_ level: MyceliumArchitectLevel,
                              _ actions: [MyceliumArchitectAction]) -> [MyceliumArchitectAction]? {
        let witnessChanges: [MyceliumArchitectAction] = changes(actions)
        guard let last: MyceliumArchitectAction = witnessChanges.last,
              let position: MyceliumArchitectPuzzle.Position = positionBeforeLast(level, witnessChanges) else {
            return nil
        }
        let rules: MyceliumArchitectPuzzle = MyceliumArchitectPuzzle(level: level)
        let moves: [MyceliumArchitectAction] = rules.moves(in: position)
        for index in order(moves.count) where moves[index] != last && MyceliumArchitectWitness.isShaped(moves[index]) {
            var altered: [MyceliumArchitectAction] = witnessChanges
            altered[altered.count - 1] = moves[index]
            let withRun: [MyceliumArchitectAction] = altered + [.run]
            guard case .played = MyceliumArchitectWitness.replay(level, actions: withRun) else { continue }
            if !MyceliumArchitectGenerator.replayWins(level, withRun) { return withRun }
        }
        return nil
    }

    /// The solution with its first action replaced by another legal move from the start (from seed order).
    static func planAltered(_ solution: MyceliumArchitectSolution,
                            level: MyceliumArchitectLevel) -> MyceliumArchitectSolution? {
        guard let first: MyceliumArchitectAction = solution.actions.first, first != .run else { return nil }
        let rules: MyceliumArchitectPuzzle = MyceliumArchitectPuzzle(level: level)
        let moves: [MyceliumArchitectAction] = rules.moves(in: rules.initialState)
        var replacement: MyceliumArchitectAction?
        for index in order(moves.count) where replacement == nil && moves[index] != first {
            replacement = moves[index]
        }
        guard let replacement: MyceliumArchitectAction = replacement else { return nil }
        var actions: [MyceliumArchitectAction] = solution.actions
        actions[0] = replacement
        return MyceliumArchitectSolution(actions: actions, work: solution.work, countsByDepth: solution.countsByDepth,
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

    /// Checks level `number`: the generated level (`MyceliumArchitectExperienceCore.generated(number:)`) equals the
    /// witness's, the solver, run on it at the band's plan length, matches the witness, and the checker finds no
    /// failure; the fresh play of the experience core starts from the witness's fingerprint after `begin` (and the
    /// tutorial's dismissal on levels 1 … 3).
    static func check(number: Int) throws {
        let entry: MyceliumArchitectManifestEntry = MyceliumArchitectManifest.entries[number - 1]
        let witness: MyceliumArchitectWitness = try witness(number)
        #expect(entry.number == number, "level \(number): manifest entry \(entry.number)")
        #expect(witness.number == number, "level \(number): witness number \(witness.number)")
        let index: Int = MyceliumArchitectExperienceCore.certifiedCandidates[number - 1]
        #expect(index == witness.skipped, "level \(number): certified candidate \(index), witness \(witness.skipped)")
        let generated: MyceliumArchitectGeneratedLevel = try MyceliumArchitectExperienceCore.generated(number: number)
        let level: MyceliumArchitectLevel = generated.level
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
        let fresh: MyceliumArchitectPlay = try MyceliumArchitectExperienceCore.freshPlay(of: level)
        #expect(fresh.stage == .playing, "level \(number): fresh play stage \(fresh.stage.rawValue)")
        if tutorialCount < witness.fingerprints.count {
            #expect(fresh.fingerprint == witness.fingerprints[tutorialCount],
                    "level \(number): fresh play fingerprint differs from the witness's")
        }
        let length: Int = MyceliumArchitectBandProfile.band(entry.band).plan
        let solution: MyceliumArchitectSolution? = MyceliumArchitectSolver.solve(level, maxDepth: length)
        let found: [String] = failures(level: level, witness: witness, solution: solution)
        #expect(found.isEmpty, Comment(rawValue: found.joined(separator: "; ")))
        #expect((solution?.work ?? Int.max) <= MyceliumArchitectSolver.workBound,
                "level \(number): solver work above bound")
        guard let solution: MyceliumArchitectSolution = solution else { return }
        #expect(solution.length == length, "level \(number): plan length \(solution.length), band length \(length)")
        #expect(solution == generated.solution, "level \(number): the solver's run differs from the certified one")
        #expect(MyceliumArchitectDifficulty(level: level, solution: solution) == witness.difficulty,
                "level \(number): difficulty differs")
    }
}

@Suite struct MyceliumArchitectRegressionSolverTests {
    /// The levels altered: level 1 (band 1, a tutorial level), level 41 (band 3) and level 81 (band 5).
    static let alteredNumbers: [Int] = [1, 41, 81]

    /// Checks level `index + 1` of group `group` (levels 10·(group − 1) + 1 … 10·group).
    static func check(group: Int, index: Int) throws {
        #expect(index >= 0 && index < 10, "group \(group): index \(index)")
        try MyceliumArchitectRegressionSolverCheck.check(number: (group - 1) * 10 + index + 1)
    }

    // MARK: The regression, ten parameterized tests of 10 levels (FR-R02G2208-001; SC-R02G2208-001; Q1)

    @Test(arguments: Array(0..<10)) func group01(index: Int) throws { try Self.check(group: 1, index: index) }
    @Test(arguments: Array(0..<10)) func group02(index: Int) throws { try Self.check(group: 2, index: index) }
    @Test(arguments: Array(0..<10)) func group03(index: Int) throws { try Self.check(group: 3, index: index) }
    @Test(arguments: Array(0..<10)) func group04(index: Int) throws { try Self.check(group: 4, index: index) }
    @Test(arguments: Array(0..<10)) func group05(index: Int) throws { try Self.check(group: 5, index: index) }
    @Test(arguments: Array(0..<10)) func group06(index: Int) throws { try Self.check(group: 6, index: index) }
    @Test(arguments: Array(0..<10)) func group07(index: Int) throws { try Self.check(group: 7, index: index) }
    @Test(arguments: Array(0..<10)) func group08(index: Int) throws { try Self.check(group: 8, index: index) }
    @Test(arguments: Array(0..<10)) func group09(index: Int) throws { try Self.check(group: 9, index: index) }
    @Test(arguments: Array(0..<10)) func group10(index: Int) throws { try Self.check(group: 10, index: index) }

    // MARK: Alterations (FR-R02G2208-002; SC-R02G2208-002; clarification Q2)

    /// The unaltered level, witness and plan give no failure, so every failure found below is the alteration's.
    @Test(arguments: alteredNumbers) func theUnalteredInputPasses(number: Int) throws {
        let generated: MyceliumArchitectGeneratedLevel = try MyceliumArchitectExperienceCore.generated(number: number)
        let witness: MyceliumArchitectWitness = try MyceliumArchitectRegressionSolverCheck.witness(number)
        let found: [String] = MyceliumArchitectRegressionSolverCheck.failures(level: generated.level, witness: witness,
                                                                              solution: generated.solution)
        #expect(found.isEmpty, "level \(number): \(found.joined(separator: "; "))")
    }

    /// Level alterations: a terminal's cell, a toxin cell, a rock cell, a fixed nutrient, a placement site, the root's
    /// cell, the growth strength or reach, the curvature or obstacle penalty, the pulses, the nutrient budget, the
    /// weight limit, the action budget, the seed limit or a starting seed, each rebuilt through the level initialiser
    /// and named first. The level is compared first, so the unaltered solution is passed and no altered level is
    /// solved.
    @Test(arguments: alteredNumbers) func levelAlterationsAreNamed(number: Int) throws {
        let generated: MyceliumArchitectGeneratedLevel = try MyceliumArchitectExperienceCore.generated(number: number)
        let witness: MyceliumArchitectWitness = try MyceliumArchitectRegressionSolverCheck.witness(number)
        var checked: Int = 0
        for part in MyceliumArchitectRegressionSolverCheck.levelParts {
            let found: [String] = MyceliumArchitectRegressionSolverCheck.levelAlterationFailures(
                part: part, witness: witness, solution: generated.solution)
            MyceliumArchitectRegressionSolverCheck.expectNamed(found, number: number, part: part)
            #expect(!(found.first ?? "").contains("refuse"),
                    "level \(number) alteration \(part): no accepted copy (\(found.first ?? "(none)"))")
            checked += 1
        }
        #expect(checked == 13, "level \(number): \(checked) level alterations, expected 13")
    }

    /// Each cell alteration changes exactly one cell of its feature (moved or added) and keeps every other feature.
    @Test(arguments: alteredNumbers) func theCellAlterationsTouchOneCell(number: Int) throws {
        let witness: MyceliumArchitectWitness = try MyceliumArchitectRegressionSolverCheck.witness(number)
        let stored: MyceliumArchitectLevel = witness.level
        let parts: [String] = ["terminal cell", "toxin cell", "rock cell", "fixed nutrient", "placement site",
                               "root cell"]
        for part in parts {
            let copy: MyceliumArchitectLevel = try MyceliumArchitectRegressionSolverCheck.altered(stored, part: part)
            let differing: [String] = MyceliumArchitectRegressionSolverCheck.levelFailures(copy, stored: stored,
                                                                                         name: "level \(number)")
            #expect(differing.count == 2, "level \(number) alteration \(part): \(differing.joined(separator: "; "))")
            #expect((differing.first ?? "").hasPrefix("level \(number): \(part) differs"),
                    "level \(number) alteration \(part): \(differing.first ?? "(none)")")
        }
    }

    /// The plan alteration: the solver's plan with its first action replaced by another legal move.
    @Test(arguments: alteredNumbers) func planActionAlterationIsNamed(number: Int) throws {
        let generated: MyceliumArchitectGeneratedLevel = try MyceliumArchitectExperienceCore.generated(number: number)
        let witness: MyceliumArchitectWitness = try MyceliumArchitectRegressionSolverCheck.witness(number)
        let copy: MyceliumArchitectSolution? = MyceliumArchitectRegressionSolverCheck.planAltered(
            generated.solution, level: generated.level)
        #expect(copy != nil, "level \(number): the plan has no action to alter")
        guard let copy: MyceliumArchitectSolution = copy else { return }
        #expect(copy != generated.solution, "level \(number): plan unchanged")
        let found: [String] = MyceliumArchitectRegressionSolverCheck.failures(level: generated.level, witness: witness,
                                                                              solution: copy)
        MyceliumArchitectRegressionSolverCheck.expectNamed(found, number: number, part: "plan action")
    }

    /// Witness alterations: an action the run does not win with, a per-action fingerprint, a per-action digest and the
    /// counterexample's arrangements count.
    @Test(arguments: alteredNumbers) func witnessAlterationsAreNamed(number: Int) throws {
        let generated: MyceliumArchitectGeneratedLevel = try MyceliumArchitectExperienceCore.generated(number: number)
        let level: MyceliumArchitectLevel = generated.level
        let witness: MyceliumArchitectWitness = try MyceliumArchitectRegressionSolverCheck.witness(number)
        var parts: [String] = []
        var copies: [MyceliumArchitectWitness] = []

        let actions: [MyceliumArchitectAction]? = MyceliumArchitectRegressionSolverCheck.actionAltered(
            level, witness.actions)
        #expect(actions != nil, "level \(number): every altered last action still wins")
        if let actions: [MyceliumArchitectAction] = actions {
            parts.append("witness action")
            copies.append(MyceliumArchitectRegressionSolverCheck.rebuilt(witness, actions: actions))
        }

        var fingerprints: [String] = witness.fingerprints
        let fingerprintIndex: Int = fingerprints.count / 2
        fingerprints[fingerprintIndex] = MyceliumArchitectRegressionSolverCheck.flipped(fingerprints[fingerprintIndex])
        parts.append("per-action fingerprint")
        copies.append(MyceliumArchitectRegressionSolverCheck.rebuilt(witness, fingerprints: fingerprints))

        var digests: [String] = witness.digests
        let digestIndex: Int = digests.count / 2
        digests[digestIndex] = MyceliumArchitectRegressionSolverCheck.flipped(digests[digestIndex])
        parts.append("per-action digest")
        copies.append(MyceliumArchitectRegressionSolverCheck.rebuilt(witness, digests: digests))

        let stored: MyceliumArchitectCounterexample = witness.counterexample
        let counterexample: MyceliumArchitectCounterexample = MyceliumArchitectCounterexample(
            depth: stored.depth, arrangements: stored.arrangements + 1, nearestMiss: stored.nearestMiss,
            arrangement: stored.arrangement, failure: stored.failure, failureWords: stored.failureWords)
        parts.append("counterexample arrangements count")
        copies.append(MyceliumArchitectRegressionSolverCheck.rebuilt(witness, counterexample: counterexample))

        #expect(copies.count == 4)
        for position in 0..<copies.count {
            let part: String = parts[position]
            let copy: MyceliumArchitectWitness = copies[position]
            #expect(copy != witness, "level \(number) alteration \(part): unchanged")
            let found: [String] = MyceliumArchitectRegressionSolverCheck.failures(level: level, witness: copy,
                                                                                  solution: generated.solution)
            MyceliumArchitectRegressionSolverCheck.expectNamed(found, number: number, part: part)
        }
    }

    /// The sixteen alteration kinds of clarification Q2: thirteen level parts, the plan action, the witness (action,
    /// fingerprint or digest) and the counterexample's arrangements count.
    @Test func thereAreSixteenAlterationKinds() {
        let kinds: Int = MyceliumArchitectRegressionSolverCheck.levelParts.count + 3
        #expect(kinds == 16, "\(kinds) alteration kinds")
        #expect(Set(MyceliumArchitectRegressionSolverCheck.levelParts).count == 13)
    }
}
