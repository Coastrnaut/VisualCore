// ErosionPainterRegressionSolverTests — feature 528 (R02-G23-08) T-R02G2308-002 (FR-R02G2308-001, 002;
// SC-R02G2308-001, 002; clarifications Q1, Q2; research R1, R2, R3, R8, R9). The solver regression of all 100 certified
// levels in ten parameterized tests of 10 levels each (research R8): the generated level
// (`ErosionPainterExperienceCore.generated(number:)`) equals the level of its witness file in
// docs/games/erosion-painter/levels (part by part and by fingerprint, research R2); the witness's actions (the raises,
// lowers, spillways and rains of the plan, then `run`) replay on a fresh play (begun, the tutorial dismissed on levels
// 1 … 3) to a win on exactly the final run and not before (no proper prefix of the arrangement actions followed by
// `run` wins), within the budget, with exactly its fingerprints (after `begin`, after `dismissTutorial` on levels
// 1 … 3, then one per action), its per-action state digests (`ErosionPainterWitness.digest(arrangement:spent:)`) and
// its terminal report (research R3); `ErosionPainterSolver.solve` at the band's plan length
// (`ErosionPainterBandProfile.band(_:).plan`) returns exactly the witness's actions with `countsByDepth[length − 1]`
// (the arrangements judged at the depth below the plan) equal to the counterexample's `arrangements`,
// `nearestMissLoss` and `nearestMiss` equal to its `nearestMiss` and `arrangement`, and `work` at most
// `ErosionPainterSolver.workBound` (20,000; counted, never timed) and equal to the witness difficulty's (research R1).
// The certified level comes from the experience core (one solver run, cached per process) and the regression runs the
// solver once more itself, so each level is solved twice. Witness files are read with the plain decoder (the level
// re-checked by its own rules; `verify()` is not run, the regression does the checking itself).
//
// The alterations (clarification Q2, research R9), each applied to a copy of level 1 (band 1, tutorial), 41 (band 3)
// or 81 (band 5) and each detected by the pure checker `ErosionPainterRegressionSolverCheck.failures`, which returns
// every failure as a string naming the level and the part ("level 41: rain site differs (…)"): a starting height, an
// editable cell, a canyon cell's target height or drain, a ridge's guard, a basin cell, an outlet, a rain site, a fixed
// cloud, the erosion rate, the capacity, the epochs, the rain amount, the reserve, the depth or drainage tolerance, the
// action budget or the cloud limit (each rebuilt through the level initialiser, the first copy of a fixed candidate
// list the level rules accept and whose fingerprint changes; a refused construction is itself a failure naming the
// part); a plan action; a witness action (one the run does not win with), a per-action fingerprint or a per-action
// digest; the counterexample's arrangements count. Cells (a feature moved one step to an empty neighbour, else an
// empty cell taken) and values are chosen from the fixed seed 2_528 by one integer rule: indices are tried from seed
// mod count, around (no random source). The unaltered input gives no failure. Explicit types, plain loops (no nested
// closure literals; CI type-check rule), short runs. Modelled on MyceliumArchitectRegressionSolverTests (feature 518).
import Foundation
@testable import ErosionPainterCore
import Testing

/// The helpers of the solver regression: witness files, the pure checker and the alteration builders.
private enum ErosionPainterRegressionSolverCheck {
    /// The repository's witness directory, found from this file (five levels up: CoreTests, ErosionPainter, the
    /// package, Packages).
    static let witnessDirectory: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("docs/games/erosion-painter/levels", isDirectory: true)

    /// The seed that fixes which feature, direction, cell and value an alteration touches first.
    static let alterationSeed: UInt64 = 2_528

    /// The stored witness of manifest number `number`, read with the plain decoder.
    static func witness(_ number: Int) throws -> ErosionPainterWitness {
        let name: String = String(format: "%03d.witness.json", number)
        let data: Data = try Data(contentsOf: witnessDirectory.appendingPathComponent(name))
        return try JSONDecoder().decode(ErosionPainterWitness.self, from: data)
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
    static func cellsText(_ cells: [ErosionPainterCell]) -> String {
        if cells.isEmpty { return "none" }
        var words: [String] = []
        for cell in cells { words.append(cell.words) }
        return words.joined(separator: ", ")
    }

    /// The failure of the cell list `part` when `cells` and `stored` differ (count or first differing cell), else nil.
    static func cellListFailure(_ cells: [ErosionPainterCell], stored: [ErosionPainterCell], name: String,
                                part: String) -> String? {
        if cells == stored { return nil }
        if cells.count != stored.count {
            return failure(name, part, "\(cells.count) cells (\(cellsText(cells))), witness \(stored.count) "
                               + "(\(cellsText(stored)))")
        }
        let index: Int = firstDifference(cells, stored)
        return failure(name, part, "cell \(index + 1): \(cells[index].words), witness \(stored[index].words)")
    }

    /// The failure of the starting heights when they differ (the first differing cell, row by row), else nil; the
    /// board size is compared separately.
    static func heightsFailure(_ level: ErosionPainterLevel, stored: ErosionPainterLevel, name: String) -> String? {
        if level.heights == stored.heights { return nil }
        guard level.width == stored.width, level.height == stored.height,
              level.heights.count == stored.heights.count else {
            return failure(name, "starting height", "the grids differ in size")
        }
        for row in 0..<level.heights.count {
            let line: [Int] = level.heights[row]
            let storedLine: [Int] = stored.heights[row]
            guard line.count == storedLine.count else {
                return failure(name, "starting height", "row \(row) differs in size")
            }
            for column in 0..<line.count where line[column] != storedLine[column] {
                let cell: ErosionPainterCell = ErosionPainterCell(column: column, row: row)
                return failure(name, "starting height", "\(cell.words): \(line[column]), witness \(storedLine[column])")
            }
        }
        return failure(name, "starting height")
    }

    /// The failures of the ridges: their cells ("ridge cell"), then, with equal cells, their guards ("ridge guard").
    static func ridgeFailures(_ level: ErosionPainterLevel, stored: ErosionPainterLevel, name: String) -> [String] {
        var cells: [ErosionPainterCell] = []
        var storedCells: [ErosionPainterCell] = []
        for ridge in level.ridges { cells.append(ridge.cell) }
        for ridge in stored.ridges { storedCells.append(ridge.cell) }
        if let text: String = cellListFailure(cells, stored: storedCells, name: name, part: "ridge cell") {
            return [text]
        }
        for index in 0..<level.ridges.count where level.ridges[index].guardHeight != stored.ridges[index].guardHeight {
            return [failure(name, "ridge guard", "\(cells[index].words): guard \(level.ridges[index].guardHeight), "
                                + "witness \(stored.ridges[index].guardHeight)")]
        }
        return []
    }

    /// The failures of the canyon: its cells in their numbered order ("canyon cell"), then, with equal cells, the
    /// target heights and drains ("canyon target height or drain").
    static func canyonFailures(_ level: ErosionPainterLevel, stored: ErosionPainterLevel, name: String) -> [String] {
        var cells: [ErosionPainterCell] = []
        var storedCells: [ErosionPainterCell] = []
        for target in level.canyon { cells.append(target.cell) }
        for target in stored.canyon { storedCells.append(target.cell) }
        if let text: String = cellListFailure(cells, stored: storedCells, name: name, part: "canyon cell") {
            return [text]
        }
        for index in 0..<level.canyon.count where level.canyon[index] != stored.canyon[index] {
            let target: ErosionPainterCanyonCell = level.canyon[index]
            let storedTarget: ErosionPainterCanyonCell = stored.canyon[index]
            return [failure(name, "canyon target height or drain",
                            "canyon \(index + 1) \(target.cell.words): target \(target.targetHeight), drain "
                                + "\(target.drain.words), witness target \(storedTarget.targetHeight), drain "
                                + "\(storedTarget.drain.words)")]
        }
        return []
    }

    /// The failures of two whole-number parts compared together (`part`, worded "first a, second b").
    static func pairFailure(_ values: (Int, Int), stored: (Int, Int), words: (String, String), name: String,
                            part: String) -> String? {
        if values.0 == stored.0 && values.1 == stored.1 { return nil }
        return failure(name, part, "\(words.0) \(values.0), \(words.1) \(values.1), witness \(words.0) \(stored.0), "
                           + "\(words.1) \(stored.1)")
    }

    /// The failure of one whole-number part, else nil.
    static func valueFailure(_ value: Int, stored: Int, name: String, part: String) -> String? {
        value == stored ? nil : failure(name, part, "\(value), witness \(stored)")
    }

    /// Every disagreement of `level` with the stored level, each naming the level and the part (research R2: the id,
    /// seed and difficulty, the board size, the floor and ceiling, the starting heights, the outlets, the ridges and
    /// their guards, the basin, the canyon with its targets and drains, the tolerances, the editable cells, the
    /// reserve, the cloud limit and action budget, the fixed clouds, the rain sites, the rain amount, the erosion rate,
    /// the capacity, the epochs, the tutorial and the fingerprint).
    static func levelFailures(_ level: ErosionPainterLevel, stored: ErosionPainterLevel, name: String) -> [String] {
        var found: [String] = []
        if level.id != stored.id { found.append(failure(name, "id", "\(level.id), witness \(stored.id)")) }
        if level.seed != stored.seed { found.append(failure(name, "seed")) }
        if let text: String = valueFailure(level.difficulty, stored: stored.difficulty, name: name,
                                           part: "difficulty") { found.append(text) }
        if level.width != stored.width || level.height != stored.height {
            found.append(failure(name, "board size", "\(level.width) × \(level.height), witness \(stored.width) × "
                                    + "\(stored.height)"))
        }
        if let text: String = pairFailure((level.floor, level.ceiling), stored: (stored.floor, stored.ceiling),
                                          words: ("floor", "ceiling"), name: name, part: "floor or ceiling") {
            found.append(text)
        }
        if let text: String = heightsFailure(level, stored: stored, name: name) { found.append(text) }
        if let text: String = cellListFailure(level.editable, stored: stored.editable, name: name,
                                              part: "editable cell") { found.append(text) }
        found.append(contentsOf: canyonFailures(level, stored: stored, name: name))
        found.append(contentsOf: ridgeFailures(level, stored: stored, name: name))
        if let text: String = cellListFailure(level.basin, stored: stored.basin, name: name, part: "basin cell") {
            found.append(text)
        }
        if let text: String = cellListFailure(level.outlets, stored: stored.outlets, name: name, part: "outlet") {
            found.append(text)
        }
        let sites: [ErosionPainterCell] = level.rainSites ?? []
        let storedSites: [ErosionPainterCell] = stored.rainSites ?? []
        if (level.rainSites == nil) != (stored.rainSites == nil) {
            found.append(failure(name, "rain site", "declared \(level.rainSites != nil), witness "
                                    + "\(stored.rainSites != nil)"))
        } else if let text: String = cellListFailure(sites, stored: storedSites, name: name, part: "rain site") {
            found.append(text)
        }
        if let text: String = cellListFailure(level.fixedRain, stored: stored.fixedRain, name: name,
                                              part: "fixed cloud") { found.append(text) }
        if let text: String = valueFailure(level.erosionRate, stored: stored.erosionRate, name: name,
                                           part: "erosion rate") { found.append(text) }
        if let text: String = valueFailure(level.capacity, stored: stored.capacity, name: name, part: "capacity") {
            found.append(text)
        }
        if let text: String = valueFailure(level.epochs, stored: stored.epochs, name: name, part: "epochs") {
            found.append(text)
        }
        if let text: String = valueFailure(level.rainAmount, stored: stored.rainAmount, name: name,
                                           part: "rain amount") { found.append(text) }
        if let text: String = valueFailure(level.reserve, stored: stored.reserve, name: name, part: "reserve") {
            found.append(text)
        }
        if let text: String = pairFailure((level.depthTolerance, level.drainageTolerance),
                                          stored: (stored.depthTolerance, stored.drainageTolerance),
                                          words: ("depth", "drainage"), name: name,
                                          part: "depth or drainage tolerance") { found.append(text) }
        if let text: String = pairFailure((level.budget, level.maxClouds), stored: (stored.budget, stored.maxClouds),
                                          words: ("budget", "cloud limit"), name: name,
                                          part: "action budget or cloud limit") { found.append(text) }
        if level.tutorial != stored.tutorial { found.append(failure(name, "tutorial")) }
        if level.fingerprint != stored.fingerprint { found.append(failure(name, "level fingerprint")) }
        return found
    }

    /// The arrangement actions of `actions` (every action but a final `run`).
    static func changes(_ actions: [ErosionPainterAction]) -> [ErosionPainterAction] {
        actions.last == .run ? Array(actions.dropLast()) : actions
    }

    /// An action in words for messages.
    static func actionText(_ action: ErosionPainterAction) -> String {
        switch action {
        case .raise(let cell): return "raise \(cell.words)"
        case .lower(let cell): return "lower \(cell.words)"
        case .spillway(let cell): return "spillway at \(cell.words)"
        case .rain(let cell): return "rain at \(cell.words)"
        case .clearRain(let cell): return "clear rain at \(cell.words)"
        case .run: return "run"
        }
    }

    /// Every failure of `level`, its stored `witness` and the solver's `solution` for `level`, each a string naming the
    /// level and the part; empty when the level equals the witness's level, the witness's actions replay on a fresh
    /// play to a win on exactly the final run and not before within the budget with exactly its fingerprints, digests
    /// and report, and the solution's actions are the witness's with `countsByDepth[length − 1]` the counterexample's
    /// arrangements, `nearestMissLoss` and `nearestMiss` the counterexample's nearest miss and arrangement, and work at
    /// most `ErosionPainterSolver.workBound` and equal to the witness difficulty's. The level parts come first, then
    /// the witness's actions, digests and fingerprints, then the counterexample and the solution, so an altered part is
    /// the first failure. A replay the play refuses is a failure, never a crash. Pure.
    static func failures(level: ErosionPainterLevel, witness: ErosionPainterWitness,
                         solution: ErosionPainterSolution?) -> [String] {
        let name: String = "level \(witness.number)"
        var found: [String] = levelFailures(level, stored: witness.level, name: name)
        let witnessChanges: [ErosionPainterAction] = changes(witness.actions)

        // The witness's actions: at least one arrangement action of the witness shape, then exactly one run last.
        if witness.actions.count < 2 { found.append(failure(name, "witness action", "\(witness.actions.count)")) }
        if witness.actions.last != .run {
            found.append(failure(name, "witness action", "the last is not the run"))
        }
        for index in 0..<witnessChanges.count where !ErosionPainterWitness.isShaped(witnessChanges[index]) {
            found.append(failure(name, "witness action", "action \(index + 1): \(actionText(witnessChanges[index]))"))
        }

        // Not before: no proper prefix of the arrangement actions followed by the run wins.
        for count in 0..<witnessChanges.count {
            let prefix: [ErosionPainterAction] = Array(witnessChanges.prefix(count)) + [.run]
            if ErosionPainterGenerator.replayWins(level, prefix) {
                found.append(failure(name, "witness action", "the run wins after \(count) actions"))
            }
        }

        // The replay on a fresh play: a win on exactly the final run, within the budget.
        switch ErosionPainterWitness.replay(level, actions: witness.actions) {
        case .refused(let error):
            found.append(failure(name, "witness action", "replay refused (\(error.reasonCode))"))
        case .played(let play, let fingerprints, let digests):
            if play.stage != .won {
                found.append(failure(name, "witness action", "replay does not win (stage \(play.stage.rawValue))"))
            }
            let spent: Int = play.actionsSpent
            if spent != witnessChanges.count || spent > level.budget {
                found.append(failure(name, "action budget or cloud limit", "spent \(spent) of \(level.budget)"))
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
                let report: ErosionPainterWitnessReport = ErosionPainterWitnessReport(level: level, report: play.report)
                if report != witness.report {
                    found.append(failure(name, "report", "outcome \(report.outcome), exported "
                                            + "\(report.ledger.exported), witness outcome \(witness.report.outcome), "
                                            + "exported \(witness.report.ledger.exported)"))
                }
            }
        }

        // The counterexample: one action below the witness's plan, its nearest miss failing as stored.
        let counterexample: ErosionPainterCounterexample = witness.counterexample
        if counterexample.depth != witnessChanges.count - 1 {
            found.append(failure(name, "counterexample depth",
                                 "\(counterexample.depth), witness actions \(witnessChanges.count)"))
        }
        let miss: ErosionPainterReport = ErosionPainterErosion.report(level, arrangement: counterexample.arrangement)
        if miss.failure != counterexample.failure {
            found.append(failure(name, "counterexample failure", "the nearest miss fails otherwise"))
        } else if level.failureDescription(counterexample.failure) != counterexample.failureWords {
            found.append(failure(name, "counterexample failure", "the words differ"))
        }

        // The solver: exactly the witness's actions, the counterexample's arrangements, nearest miss and its
        // arrangement, work within the bound and equal to the witness difficulty's.
        guard let solution: ErosionPainterSolution = solution else {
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
        if solution.work > ErosionPainterSolver.workBound {
            found.append(failure(name, "solver work", "\(solution.work) exceeds \(ErosionPainterSolver.workBound)"))
        }
        if solution.work != witness.difficulty.work {
            found.append(failure(name, "solver work", "\(solution.work), witness \(witness.difficulty.work)"))
        }
        return found
    }

    // MARK: Alteration builders

    /// The editable parts of a level, rebuilt through the level initialiser by ``build()``.
    struct LevelParts {
        /// The level the parts came from (id, seed, difficulty, board size, floor, ceiling and tutorial are kept).
        let source: ErosionPainterLevel
        /// The starting heights, [row][column].
        var heights: [[Int]]
        /// The outlets, in their numbered order.
        var outlets: [ErosionPainterCell]
        /// The protected ridges with their guards.
        var ridges: [ErosionPainterRidge]
        /// The flood basin cells.
        var basin: [ErosionPainterCell]
        /// The target canyon, in its numbered order.
        var canyon: [ErosionPainterCanyonCell]
        /// The drainage tolerance.
        var drainageTolerance: Int
        /// The depth tolerance.
        var depthTolerance: Int
        /// The editable cells.
        var editable: [ErosionPainterCell]
        /// The material reserve.
        var reserve: Int
        /// The placed cloud limit.
        var maxClouds: Int
        /// The fixed rain cells (fixed clouds).
        var fixedRain: [ErosionPainterCell]
        /// The rain amount.
        var rainAmount: Int
        /// The erosion rate.
        var erosionRate: Int
        /// The capacity factor.
        var capacity: Int
        /// The epochs of a run.
        var epochs: Int
        /// The action budget.
        var budget: Int
        /// The rain sites (nil: clouds anywhere).
        var rainSites: [ErosionPainterCell]?

        /// The parts of `level`, unchanged.
        init(_ level: ErosionPainterLevel) {
            source = level
            heights = level.heights
            outlets = level.outlets
            ridges = level.ridges
            basin = level.basin
            canyon = level.canyon
            drainageTolerance = level.drainageTolerance
            depthTolerance = level.depthTolerance
            editable = level.editable
            reserve = level.reserve
            maxClouds = level.maxClouds
            fixedRain = level.fixedRain
            rainAmount = level.rainAmount
            erosionRate = level.erosionRate
            capacity = level.capacity
            epochs = level.epochs
            budget = level.budget
            rainSites = level.rainSites
        }

        /// The level of these parts, checked by the level rules (the "already won" rule included).
        func build() throws(ErosionPainterError) -> ErosionPainterLevel {
            try ErosionPainterLevel(id: source.id, seed: source.seed, difficulty: source.difficulty,
                                    width: source.width, height: source.height, heights: heights, floor: source.floor,
                                    ceiling: source.ceiling, outlets: outlets, ridges: ridges, basin: basin,
                                    canyon: canyon, drainageTolerance: drainageTolerance,
                                    depthTolerance: depthTolerance, editable: editable, reserve: reserve,
                                    maxClouds: maxClouds, fixedRain: fixedRain, rainAmount: rainAmount,
                                    erosionRate: erosionRate, capacity: capacity, epochs: epochs, budget: budget,
                                    tutorial: source.tutorial, rainSites: rainSites)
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
    static func directionOrder() -> [ErosionPainterDirection] {
        let all: [ErosionPainterDirection] = ErosionPainterDirection.allCases
        var directions: [ErosionPainterDirection] = []
        for index in order(all.count) { directions.append(all[index]) }
        return directions
    }

    /// The first of `candidates` the level rules accept with a changed fingerprint; when none is, the first candidate
    /// rebuilt (so the refusal is reported); with no candidate, `level` itself (reported as unchanged).
    static func firstAccepted(_ level: ErosionPainterLevel,
                              _ candidates: [LevelParts]) throws(ErosionPainterError) -> ErosionPainterLevel {
        for parts in candidates {
            if let copy: ErosionPainterLevel = try? parts.build(), copy.fingerprint != level.fingerprint {
                return copy
            }
        }
        guard let first: LevelParts = candidates.first else { return level }
        return try first.build()
    }

    /// The candidates of one whole-number part: `parts` with `apply` given each delta in turn.
    static func deltaCandidates(_ level: ErosionPainterLevel, _ deltas: [Int],
                                _ apply: (inout LevelParts, Int) -> Void) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for delta in deltas {
            var parts: LevelParts = LevelParts(level)
            apply(&parts, delta)
            candidates.append(parts)
        }
        return candidates
    }

    /// The cell features an alteration may move or add: one of the five cell lists.
    enum CellPart {
        /// The editable cells.
        case editable
        /// The flood basin cells.
        case basin
        /// The outlets (edge cells only; replaced, never added beyond three).
        case outlet
        /// The rain sites.
        case rainSite
        /// The fixed rain cells.
        case fixedCloud
    }

    /// The cells of `part` in `parts`.
    static func cells(_ parts: LevelParts, _ part: CellPart) -> [ErosionPainterCell] {
        switch part {
        case .editable: return parts.editable
        case .basin: return parts.basin
        case .outlet: return parts.outlets
        case .rainSite: return parts.rainSites ?? []
        case .fixedCloud: return parts.fixedRain
        }
    }

    /// `parts` with cell `index` of `part` set to `cell` (appended when `index` is the list's count).
    static func setting(_ parts: LevelParts, _ part: CellPart, index: Int, cell: ErosionPainterCell) -> LevelParts {
        var copy: LevelParts = parts
        var list: [ErosionPainterCell] = cells(parts, part)
        if index < list.count { list[index] = cell } else { list.append(cell) }
        switch part {
        case .editable: copy.editable = list
        case .basin: copy.basin = list
        case .outlet: copy.outlets = list
        case .rainSite: copy.rainSites = list
        case .fixedCloud: copy.fixedRain = list
        }
        return copy
    }

    /// Whether `cell` is empty on `level`: on the board and none of the outlets, ridges, basin, canyon, editable cells,
    /// fixed rain or rain sites (so a feature moved there breaks no overlap rule); an outlet's cell must also lie on
    /// the edge.
    static func isEmpty(_ cell: ErosionPainterCell, on level: ErosionPainterLevel, part: CellPart) -> Bool {
        guard level.contains(cell) else { return false }
        if part == .outlet && !(cell.column == 0 || cell.row == 0 || cell.column == level.width - 1
                                || cell.row == level.height - 1) { return false }
        if level.outlets.contains(cell) || level.basin.contains(cell) || level.editable.contains(cell)
            || level.fixedRain.contains(cell) || (level.rainSites ?? []).contains(cell) { return false }
        for ridge in level.ridges where ridge.cell == cell { return false }
        for target in level.canyon where target.cell == cell { return false }
        return true
    }

    /// The candidates that alter a cell of `part`: each cell (from seed order) moved one step (directions from seed
    /// order) to an empty neighbour; then each cell replaced by an empty cell (board cells in row-major order from seed
    /// order); then an empty cell added, so a level without a fixed cloud still gets one.
    static func cellCandidates(_ level: ErosionPainterLevel, _ part: CellPart) -> [LevelParts] {
        let parts: LevelParts = LevelParts(level)
        let list: [ErosionPainterCell] = cells(parts, part)
        let directions: [ErosionPainterDirection] = directionOrder()
        var candidates: [LevelParts] = []
        for index in order(list.count) {
            for direction in directions {
                let neighbour: ErosionPainterCell = list[index].moved(direction)
                if isEmpty(neighbour, on: level, part: part) {
                    candidates.append(setting(parts, part, index: index, cell: neighbour))
                }
            }
        }
        let total: Int = level.width * level.height
        var empty: [ErosionPainterCell] = []
        for position in order(total) {
            let cell: ErosionPainterCell = ErosionPainterCell(column: position % level.width,
                                                              row: position / level.width)
            if isEmpty(cell, on: level, part: part) { empty.append(cell) }
        }
        for index in order(list.count) {
            for cell in empty { candidates.append(setting(parts, part, index: index, cell: cell)) }
        }
        for cell in empty { candidates.append(setting(parts, part, index: list.count, cell: cell)) }
        return candidates
    }

    /// A starting height altered: cells from seed order (row-major), each one more, else one less.
    static func heightAltered(_ level: ErosionPainterLevel) throws(ErosionPainterError) -> ErosionPainterLevel {
        var candidates: [LevelParts] = []
        for position in order(level.width * level.height) {
            let row: Int = position / level.width
            let column: Int = position % level.width
            for delta in [1, -1] {
                var parts: LevelParts = LevelParts(level)
                parts.heights[row][column] += delta
                candidates.append(parts)
            }
        }
        return try firstAccepted(level, candidates)
    }

    /// A canyon cell's target height or drain altered: canyon cells from seed order, the target one more or one less;
    /// then the drain turned to each other direction (from seed order).
    static func canyonAltered(_ level: ErosionPainterLevel) throws(ErosionPainterError) -> ErosionPainterLevel {
        var candidates: [LevelParts] = []
        for index in order(level.canyon.count) {
            let target: ErosionPainterCanyonCell = level.canyon[index]
            for delta in [1, -1] {
                var parts: LevelParts = LevelParts(level)
                parts.canyon[index] = ErosionPainterCanyonCell(cell: target.cell, drain: target.drain,
                                                               targetHeight: target.targetHeight + delta)
                candidates.append(parts)
            }
        }
        for index in order(level.canyon.count) {
            let target: ErosionPainterCanyonCell = level.canyon[index]
            for direction in directionOrder() where direction != target.drain {
                var parts: LevelParts = LevelParts(level)
                parts.canyon[index] = ErosionPainterCanyonCell(cell: target.cell, drain: direction,
                                                               targetHeight: target.targetHeight)
                candidates.append(parts)
            }
        }
        return try firstAccepted(level, candidates)
    }

    /// A ridge's guard altered: ridges from seed order, the guard one more, else one less.
    static func guardAltered(_ level: ErosionPainterLevel) throws(ErosionPainterError) -> ErosionPainterLevel {
        var candidates: [LevelParts] = []
        for index in order(level.ridges.count) {
            let ridge: ErosionPainterRidge = level.ridges[index]
            for delta in [1, -1] {
                var parts: LevelParts = LevelParts(level)
                parts.ridges[index] = ErosionPainterRidge(cell: ridge.cell, guardHeight: ridge.guardHeight + delta)
                candidates.append(parts)
            }
        }
        return try firstAccepted(level, candidates)
    }

    /// The level altered at `part` (one of ``levelParts``); a whole-number part is one more or one less (pairs: the
    /// first value, then the second).
    static func altered(_ level: ErosionPainterLevel, part: String) throws(ErosionPainterError) -> ErosionPainterLevel {
        switch part {
        case "starting height": return try heightAltered(level)
        case "editable cell": return try firstAccepted(level, cellCandidates(level, .editable))
        case "canyon target height or drain": return try canyonAltered(level)
        case "ridge guard": return try guardAltered(level)
        case "basin cell": return try firstAccepted(level, cellCandidates(level, .basin))
        case "outlet": return try firstAccepted(level, cellCandidates(level, .outlet))
        case "rain site": return try firstAccepted(level, cellCandidates(level, .rainSite))
        case "fixed cloud": return try firstAccepted(level, cellCandidates(level, .fixedCloud))
        case "erosion rate":
            return try firstAccepted(level, deltaCandidates(level, [1, -1]) { $0.erosionRate += $1 })
        case "capacity":
            return try firstAccepted(level, deltaCandidates(level, [1, -1]) { $0.capacity += $1 })
        case "epochs":
            return try firstAccepted(level, deltaCandidates(level, [-1, 1]) { $0.epochs += $1 })
        case "rain amount":
            return try firstAccepted(level, deltaCandidates(level, [1, -1]) { $0.rainAmount += $1 })
        case "reserve":
            return try firstAccepted(level, deltaCandidates(level, [-1, 1]) { $0.reserve += $1 })
        case "depth or drainage tolerance":
            let depth: [LevelParts] = deltaCandidates(level, [1, -1]) { $0.depthTolerance += $1 }
            let drainage: [LevelParts] = deltaCandidates(level, [1, -1]) { $0.drainageTolerance += $1 }
            return try firstAccepted(level, depth + drainage)
        default:
            let budget: [LevelParts] = deltaCandidates(level, [-1, 1]) { $0.budget += $1 }
            let clouds: [LevelParts] = deltaCandidates(level, [1, -1]) { $0.maxClouds += $1 }
            return try firstAccepted(level, budget + clouds)
        }
    }

    /// The fifteen level parts of clarification Q2, as the checker names them.
    static let levelParts: [String] = ["starting height", "editable cell", "canyon target height or drain",
                                       "ridge guard", "basin cell", "outlet", "rain site", "fixed cloud",
                                       "erosion rate", "capacity", "epochs", "rain amount", "reserve",
                                       "depth or drainage tolerance", "action budget or cloud limit"]

    /// The level parts whose alteration moves or adds one cell of a feature.
    static let cellParts: [String] = ["editable cell", "basin cell", "outlet", "rain site", "fixed cloud"]

    /// The failures of the level alteration of `part`: those of the altered copy, or one failure naming `part` when
    /// the level rules refuse the copy, or one "unchanged" failure when the copy's fingerprint is the stored one.
    static func levelAlterationFailures(part: String, witness: ErosionPainterWitness,
                                        solution: ErosionPainterSolution?) -> [String] {
        let name: String = "level \(witness.number)"
        let copy: ErosionPainterLevel
        do {
            copy = try altered(witness.level, part: part)
        } catch {
            return [failure(name, part, "the level rules refuse the copy: \(error.reasonCode)")]
        }
        if copy.fingerprint == witness.level.fingerprint { return ["\(name): \(part) unchanged"] }
        return failures(level: copy, witness: witness, solution: solution)
    }

    /// `witness` with the given parts replaced (the internal initialiser; nothing is checked).
    static func rebuilt(_ witness: ErosionPainterWitness, actions: [ErosionPainterAction]? = nil,
                        digests: [String]? = nil, fingerprints: [String]? = nil,
                        counterexample: ErosionPainterCounterexample? = nil) -> ErosionPainterWitness {
        ErosionPainterWitness(number: witness.number, level: witness.level, actions: actions ?? witness.actions,
                              digests: digests ?? witness.digests, fingerprints: fingerprints ?? witness.fingerprints,
                              report: witness.report, counterexample: counterexample ?? witness.counterexample,
                              difficulty: witness.difficulty, skipped: witness.skipped)
    }

    /// `text` with its first hex character changed.
    static func flipped(_ text: String) -> String {
        let first: Character = text.first ?? "0"
        return (first == "0" ? "1" : "0") + text.dropFirst()
    }

    /// The position before the last of `changes` on `level`: the start with every earlier change applied (nil when
    /// the rules refuse one).
    static func positionBeforeLast(_ level: ErosionPainterLevel,
                                   _ changes: [ErosionPainterAction]) -> ErosionPainterPuzzle.Position? {
        let rules: ErosionPainterPuzzle = ErosionPainterPuzzle(level: level)
        var position: ErosionPainterPuzzle.Position = rules.initialState
        for index in 0..<max(0, changes.count - 1) {
            guard let next: ErosionPainterPuzzle.Position = rules.apply(changes[index], to: position) else {
                return nil
            }
            position = next
        }
        return position
    }

    /// The witness actions with the last arrangement action altered so the run no longer wins with them: the first of
    /// the puzzle contract's legal raise, lower, spillway and rain moves at that point (from seed order, the original
    /// action excluded) that the run does not win with, the run kept last. Nil when every such move still wins.
    static func actionAltered(_ level: ErosionPainterLevel,
                              _ actions: [ErosionPainterAction]) -> [ErosionPainterAction]? {
        let witnessChanges: [ErosionPainterAction] = changes(actions)
        guard let last: ErosionPainterAction = witnessChanges.last,
              let position: ErosionPainterPuzzle.Position = positionBeforeLast(level, witnessChanges) else {
            return nil
        }
        let rules: ErosionPainterPuzzle = ErosionPainterPuzzle(level: level)
        let moves: [ErosionPainterAction] = rules.moves(in: position)
        for index in order(moves.count) where moves[index] != last && ErosionPainterWitness.isShaped(moves[index]) {
            var altered: [ErosionPainterAction] = witnessChanges
            altered[altered.count - 1] = moves[index]
            let withRun: [ErosionPainterAction] = altered + [.run]
            guard case .played = ErosionPainterWitness.replay(level, actions: withRun) else { continue }
            if !ErosionPainterGenerator.replayWins(level, withRun) { return withRun }
        }
        return nil
    }

    /// The solution with its first action replaced by another legal move from the start (from seed order).
    static func planAltered(_ solution: ErosionPainterSolution,
                            level: ErosionPainterLevel) -> ErosionPainterSolution? {
        guard let first: ErosionPainterAction = solution.actions.first, first != .run else { return nil }
        let rules: ErosionPainterPuzzle = ErosionPainterPuzzle(level: level)
        let moves: [ErosionPainterAction] = rules.moves(in: rules.initialState)
        var replacement: ErosionPainterAction?
        for index in order(moves.count) where replacement == nil && moves[index] != first {
            replacement = moves[index]
        }
        guard let replacement: ErosionPainterAction = replacement else { return nil }
        var actions: [ErosionPainterAction] = solution.actions
        actions[0] = replacement
        return ErosionPainterSolution(actions: actions, work: solution.work, countsByDepth: solution.countsByDepth,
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

    /// Checks level `number`: the generated level (`ErosionPainterExperienceCore.generated(number:)`) equals the
    /// witness's, the solver, run on it at the band's plan length, matches the witness, and the checker finds no
    /// failure; the fresh play of the experience core starts from the witness's fingerprint after `begin` (and the
    /// tutorial's dismissal on levels 1 … 3).
    static func check(number: Int) throws {
        let entry: ErosionPainterManifestEntry = ErosionPainterManifest.entries[number - 1]
        let witness: ErosionPainterWitness = try witness(number)
        #expect(entry.number == number, "level \(number): manifest entry \(entry.number)")
        #expect(witness.number == number, "level \(number): witness number \(witness.number)")
        let index: Int = ErosionPainterExperienceCore.certifiedCandidates[number - 1]
        #expect(index == witness.skipped, "level \(number): certified candidate \(index), witness \(witness.skipped)")
        let generated: ErosionPainterGeneratedLevel = try ErosionPainterExperienceCore.generated(number: number)
        let level: ErosionPainterLevel = generated.level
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
        let fresh: ErosionPainterPlay = try ErosionPainterExperienceCore.freshPlay(of: level)
        #expect(fresh.stage == .playing, "level \(number): fresh play stage \(fresh.stage.rawValue)")
        if tutorialCount < witness.fingerprints.count {
            #expect(fresh.fingerprint == witness.fingerprints[tutorialCount],
                    "level \(number): fresh play fingerprint differs from the witness's")
        }
        let length: Int = ErosionPainterBandProfile.band(entry.band).plan
        let solution: ErosionPainterSolution? = ErosionPainterSolver.solve(level, maxDepth: length)
        let found: [String] = failures(level: level, witness: witness, solution: solution)
        #expect(found.isEmpty, Comment(rawValue: found.joined(separator: "; ")))
        #expect((solution?.work ?? Int.max) <= ErosionPainterSolver.workBound,
                "level \(number): solver work above bound")
        guard let solution: ErosionPainterSolution = solution else { return }
        #expect(solution.length == length, "level \(number): plan length \(solution.length), band length \(length)")
        #expect(solution == generated.solution, "level \(number): the solver's run differs from the certified one")
        #expect(ErosionPainterDifficulty(level: level, solution: solution) == witness.difficulty,
                "level \(number): difficulty differs")
    }
}

@Suite struct ErosionPainterRegressionSolverTests {
    /// The levels altered: level 1 (band 1, a tutorial level), level 41 (band 3) and level 81 (band 5).
    static let alteredNumbers: [Int] = [1, 41, 81]

    /// Checks level `index + 1` of group `group` (levels 10·(group − 1) + 1 … 10·group).
    static func check(group: Int, index: Int) throws {
        #expect(index >= 0 && index < 10, "group \(group): index \(index)")
        try ErosionPainterRegressionSolverCheck.check(number: (group - 1) * 10 + index + 1)
    }

    // MARK: The regression, ten parameterized tests of 10 levels (FR-R02G2308-001; SC-R02G2308-001; Q1)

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

    // MARK: Alterations (FR-R02G2308-002; SC-R02G2308-002; clarification Q2)

    /// The unaltered level, witness and plan give no failure, so every failure found below is the alteration's.
    @Test(arguments: alteredNumbers) func theUnalteredInputPasses(number: Int) throws {
        let generated: ErosionPainterGeneratedLevel = try ErosionPainterExperienceCore.generated(number: number)
        let witness: ErosionPainterWitness = try ErosionPainterRegressionSolverCheck.witness(number)
        let found: [String] = ErosionPainterRegressionSolverCheck.failures(level: generated.level, witness: witness,
                                                                           solution: generated.solution)
        #expect(found.isEmpty, "level \(number): \(found.joined(separator: "; "))")
    }

    /// Level alterations: a starting height, an editable cell, a canyon cell's target height or drain, a ridge's
    /// guard, a basin cell, an outlet, a rain site, a fixed cloud, the erosion rate, the capacity, the epochs, the rain
    /// amount, the reserve, the depth or drainage tolerance, the action budget or the cloud limit, each rebuilt
    /// through the level initialiser and named first. The level is compared first, so the unaltered solution is
    /// passed and no altered level is solved.
    @Test(arguments: alteredNumbers) func levelAlterationsAreNamed(number: Int) throws {
        let generated: ErosionPainterGeneratedLevel = try ErosionPainterExperienceCore.generated(number: number)
        let witness: ErosionPainterWitness = try ErosionPainterRegressionSolverCheck.witness(number)
        var checked: Int = 0
        for part in ErosionPainterRegressionSolverCheck.levelParts {
            let found: [String] = ErosionPainterRegressionSolverCheck.levelAlterationFailures(
                part: part, witness: witness, solution: generated.solution)
            ErosionPainterRegressionSolverCheck.expectNamed(found, number: number, part: part)
            #expect(!(found.first ?? "").contains("refuse"),
                    "level \(number) alteration \(part): no accepted copy (\(found.first ?? "(none)"))")
            checked += 1
        }
        #expect(checked == 15, "level \(number): \(checked) level alterations, expected 15")
    }

    /// Each level alteration changes exactly its part (one cell moved or added, or one value) and keeps every other
    /// part: the checker finds the part and the level fingerprint, nothing else.
    @Test(arguments: alteredNumbers) func theLevelAlterationsTouchOnePart(number: Int) throws {
        let witness: ErosionPainterWitness = try ErosionPainterRegressionSolverCheck.witness(number)
        let stored: ErosionPainterLevel = witness.level
        for part in ErosionPainterRegressionSolverCheck.levelParts {
            let copy: ErosionPainterLevel = try ErosionPainterRegressionSolverCheck.altered(stored, part: part)
            let differing: [String] = ErosionPainterRegressionSolverCheck.levelFailures(copy, stored: stored,
                                                                                      name: "level \(number)")
            #expect(differing.count == 2, "level \(number) alteration \(part): \(differing.joined(separator: "; "))")
            #expect((differing.first ?? "").hasPrefix("level \(number): \(part) differs"),
                    "level \(number) alteration \(part): \(differing.first ?? "(none)")")
            #expect(differing.last == "level \(number): level fingerprint differs",
                    "level \(number) alteration \(part): \(differing.last ?? "(none)")")
        }
    }

    /// The cell alterations change one cell of their feature: the copy's list differs from the stored one in exactly
    /// one cell (moved, replaced or added).
    @Test(arguments: alteredNumbers) func theCellAlterationsTouchOneCell(number: Int) throws {
        let witness: ErosionPainterWitness = try ErosionPainterRegressionSolverCheck.witness(number)
        let stored: ErosionPainterLevel = witness.level
        let kinds: [ErosionPainterRegressionSolverCheck.CellPart] = [.editable, .basin, .outlet, .rainSite, .fixedCloud]
        for position in 0..<kinds.count {
            let part: String = ErosionPainterRegressionSolverCheck.cellParts[position]
            let copy: ErosionPainterLevel = try ErosionPainterRegressionSolverCheck.altered(stored, part: part)
            let before: Set<ErosionPainterCell> = Set(ErosionPainterRegressionSolverCheck.cells(
                ErosionPainterRegressionSolverCheck.LevelParts(stored), kinds[position]))
            let after: Set<ErosionPainterCell> = Set(ErosionPainterRegressionSolverCheck.cells(
                ErosionPainterRegressionSolverCheck.LevelParts(copy), kinds[position]))
            let added: Int = after.subtracting(before).count
            let removed: Int = before.subtracting(after).count
            #expect(added == 1 && removed <= 1,
                    "level \(number) alteration \(part): \(added) added, \(removed) removed")
        }
    }

    /// The plan alteration: the solver's plan with its first action replaced by another legal move.
    @Test(arguments: alteredNumbers) func planActionAlterationIsNamed(number: Int) throws {
        let generated: ErosionPainterGeneratedLevel = try ErosionPainterExperienceCore.generated(number: number)
        let witness: ErosionPainterWitness = try ErosionPainterRegressionSolverCheck.witness(number)
        let copy: ErosionPainterSolution? = ErosionPainterRegressionSolverCheck.planAltered(generated.solution,
                                                                                           level: generated.level)
        #expect(copy != nil, "level \(number): the plan has no action to alter")
        guard let copy: ErosionPainterSolution = copy else { return }
        #expect(copy != generated.solution, "level \(number): plan unchanged")
        let found: [String] = ErosionPainterRegressionSolverCheck.failures(level: generated.level, witness: witness,
                                                                           solution: copy)
        ErosionPainterRegressionSolverCheck.expectNamed(found, number: number, part: "plan action")
    }

    /// Witness alterations: an action the run does not win with, a per-action fingerprint, a per-action digest and the
    /// counterexample's arrangements count.
    @Test(arguments: alteredNumbers) func witnessAlterationsAreNamed(number: Int) throws {
        let generated: ErosionPainterGeneratedLevel = try ErosionPainterExperienceCore.generated(number: number)
        let level: ErosionPainterLevel = generated.level
        let witness: ErosionPainterWitness = try ErosionPainterRegressionSolverCheck.witness(number)
        var parts: [String] = []
        var copies: [ErosionPainterWitness] = []

        let actions: [ErosionPainterAction]? = ErosionPainterRegressionSolverCheck.actionAltered(level,
                                                                                                witness.actions)
        #expect(actions != nil, "level \(number): every altered last action still wins")
        if let actions: [ErosionPainterAction] = actions {
            parts.append("witness action")
            copies.append(ErosionPainterRegressionSolverCheck.rebuilt(witness, actions: actions))
        }

        var fingerprints: [String] = witness.fingerprints
        let fingerprintIndex: Int = fingerprints.count / 2
        fingerprints[fingerprintIndex] = ErosionPainterRegressionSolverCheck.flipped(fingerprints[fingerprintIndex])
        parts.append("per-action fingerprint")
        copies.append(ErosionPainterRegressionSolverCheck.rebuilt(witness, fingerprints: fingerprints))

        var digests: [String] = witness.digests
        let digestIndex: Int = digests.count / 2
        digests[digestIndex] = ErosionPainterRegressionSolverCheck.flipped(digests[digestIndex])
        parts.append("per-action digest")
        copies.append(ErosionPainterRegressionSolverCheck.rebuilt(witness, digests: digests))

        let stored: ErosionPainterCounterexample = witness.counterexample
        let counterexample: ErosionPainterCounterexample = ErosionPainterCounterexample(
            depth: stored.depth, arrangements: stored.arrangements + 1, nearestMiss: stored.nearestMiss,
            arrangement: stored.arrangement, failure: stored.failure, failureWords: stored.failureWords)
        parts.append("counterexample arrangements count")
        copies.append(ErosionPainterRegressionSolverCheck.rebuilt(witness, counterexample: counterexample))

        #expect(copies.count == 4)
        for position in 0..<copies.count {
            let part: String = parts[position]
            let copy: ErosionPainterWitness = copies[position]
            #expect(copy != witness, "level \(number) alteration \(part): unchanged")
            let found: [String] = ErosionPainterRegressionSolverCheck.failures(level: level, witness: copy,
                                                                               solution: generated.solution)
            ErosionPainterRegressionSolverCheck.expectNamed(found, number: number, part: part)
        }
    }

    /// The alteration kinds of clarification Q2: the fifteen level parts it names, the plan action, the witness
    /// (action, fingerprint or digest) and the counterexample's arrangements count, each named once.
    @Test func everyAlterationKindIsNamed() {
        let levelParts: [String] = ErosionPainterRegressionSolverCheck.levelParts
        #expect(levelParts.count == 15, "\(levelParts.count) level parts")
        #expect(Set(levelParts).count == levelParts.count, "a level part is named twice")
        let kinds: Int = levelParts.count + 3
        #expect(kinds == 18, "\(kinds) alteration kinds")
        for part in ErosionPainterRegressionSolverCheck.cellParts {
            #expect(levelParts.contains(part), "cell part \(part) is not a level part")
        }
    }
}
