// StarlightSurveyorsRegressionSolverTests — feature 548 (R02-G25-08) T-R02G2508-002, agent B (FR-R02G2508-001, 002,
// 007; SC-R02G2508-001, 002; clarifications Q1, Q2, Q5; research R1, R2, R3, R10, R11). The solver regression of all
// 100 certified levels in ten parameterized tests of 10 levels each: the generated level
// (`StarlightSurveyorsExperienceCore.generated(number:)`) equals the level of its witness file in
// docs/games/starlight-surveyors/levels part by part (id, seed, difficulty, star positions and kinds, lenses, near
// depth, zoom list, starting zoom, start angles, turnable gimbals, checkpoints, budget, tutorial) and by fingerprint;
// the witness's actions (the plan's turns, zooms and locks, then `commit`) replay on a fresh play (`freshPlay(of:)`:
// begun, the tutorial dismissed on levels 1 … 3) to a win on exactly the final `commit` and not before (no proper
// prefix of the actions before `commit` followed by `commit` wins), within the action budget, with exactly its
// fingerprints (after `begin`, after `dismissTutorial` on levels 1 … 3, then one per action), its per-action state
// digests (`StarlightSurveyorsWitness.digest(_:)` of each `Position(pose:locks:actionsSpent:)`) and its commit report
// (`StarlightSurveyorsWitnessReport(report:)`); the replay is this file's own, independent of the witness type's
// internal replay (research R3). `StarlightSurveyorsSolver.solve` at the band's plan length
// (`StarlightSurveyorsBandProfile.band(StarlightSurveyorsProgress.band(of:)).plan`: 3, 4, 5, 6, 7) returns exactly the
// witness's actions, with `countsByDepth` equal to the counterexample's and the difficulty's and its last entry equal
// to the counterexample's `states`, `nearestMissLoss`, `nearestMiss` and `nearestMissFailure` equal to the
// counterexample's `nearestMiss`, `moves` and `failure`, `posesSettled` and `passing` equal to the difficulty's, and
// `work` at most `StarlightSurveyorsSolver.workBound` (486,031; counted, never timed; the largest is 3,234, level 92)
// and equal to the difficulty's. A missing or unreadable witness fails naming the level and the file with the
// decoder's `malformed` or `newerSchema` reason, never skipped; a nil search fails with the level number. Witness
// files are read with the plain decoder (the level re-checked by its own rules; `verify()` is not run, the regression
// does the checking itself).
//
// The alterations (clarification Q2), each applied to a copy of level 1 (band 1, tutorial), 41 (band 3) or 81 (band 5)
// and each detected by the pure checker `StarlightSurveyorsRegressionSolverCheck.failures`, which returns every failure
// as a string naming the level and the part ("level 41: checkpoint differs (…)"): a star's position (a coordinate ±1),
// a star's kind (a plain star made bright), a lens (its centre ±1, else its radius), the near depth (±1), the zoom list
// (a missing setting inserted), the starting zoom (another listed setting), a start angle (one 5° step, x and z
// wrapping), the turnable gimbals (a missing gimbal added, else one removed), a checkpoint (a pair's lens replaced by
// one its checkpoint does not use, else the last checkpoint repeated, "2 checkpoints, witness 1" on level 1), the
// action budget (±1) or the tutorial flag (each rebuilt through the public level initialiser, the first copy of a fixed
// candidate list the level rules accept whose fingerprint changes and whose other parts stay as stored; a refused
// construction is itself a failure naming the part); a plan action (the solution's first move replaced by another
// legal move from the start); a witness action (the final lock removed, so the commit fails `unfinished`), a per-action
// fingerprint, a per-action state digest and the counterexample's `states` count (each witness kind edited in the JSON
// tree and decoded with the plain decoder, research R11). Stars, lenses, axes, pairs, settings and values are chosen
// from the fixed seed 2_549 by one integer rule: indices are tried from seed mod count, around (no random source). The
// unaltered input gives no failure. Explicit types, plain loops (no nested closure literals; CI type-check rule), short
// runs, no wall-clock asserts. Modelled on CrystalQuarryRegressionSolverTests (feature 538, R02-G24-08).
import Foundation
@testable import StarlightSurveyorsCore
import Testing

/// The helpers of the solver regression: witness files, the pure checker and the alteration builders.
private enum StarlightSurveyorsRegressionSolverCheck {
    /// The repository's witness directory, found from this file (five levels up: CoreTests, StarlightSurveyors, the
    /// package, Packages).
    static let witnessDirectory: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("docs/games/starlight-surveyors/levels", isDirectory: true)

    /// The seed that fixes which star, coordinate, lens, axis, pair, setting and value an alteration touches first.
    static let alterationSeed: UInt64 = 2_549

    /// A witness file that cannot be read: the level, the file and the decoder's reason.
    struct WitnessFileError: Error, CustomStringConvertible {
        /// The manifest number of the level.
        let number: Int
        /// The file name, `NNN.witness.json`.
        let file: String
        /// The decoder's reason: `.malformed(…)` or `.newerSchema(s)`.
        let reason: StarlightSurveyorsError

        /// "level N: witness file NNN.witness.json refused: r02-g25.malformed (unreadable)".
        var description: String {
            let detail: String
            switch reason {
            case .malformed(let text): detail = text
            case .newerSchema(let schema): detail = "schema \(schema)"
            default: detail = ""
            }
            return "level \(number): witness file \(file) refused: \(reason.reasonCode) (\(detail))"
        }
    }

    /// The file name of the witness of manifest number `number`.
    static func fileName(_ number: Int) -> String { String(format: "%03d.witness.json", number) }

    /// The stored witness bytes of manifest number `number`.
    static func witnessData(_ number: Int) throws -> Data {
        do {
            return try Data(contentsOf: witnessDirectory.appendingPathComponent(fileName(number)))
        } catch {
            throw WitnessFileError(number: number, file: fileName(number), reason: .malformed("unreadable"))
        }
    }

    /// `data` decoded with the plain decoder (the level re-checked by its own rules, `verify()` not run), the schema
    /// probed first as ``StarlightSurveyorsWitness/decode(_:)`` does: a schema above the witness schema is
    /// `.newerSchema(s)`, damaged JSON, missing keys, a refused level or a schema below 1 are `.malformed(…)`.
    static func plainWitness(_ data: Data, number: Int) throws -> StarlightSurveyorsWitness {
        struct Probe: Decodable { let schema: Int }
        let file: String = fileName(number)
        guard let probe: Probe = try? JSONDecoder().decode(Probe.self, from: data) else {
            throw WitnessFileError(number: number, file: file, reason: .malformed("unreadable"))
        }
        if probe.schema > StarlightSurveyorsWitness.schema {
            throw WitnessFileError(number: number, file: file, reason: .newerSchema(probe.schema))
        }
        if probe.schema < 1 {
            throw WitnessFileError(number: number, file: file, reason: .malformed("schema \(probe.schema)"))
        }
        guard let witness: StarlightSurveyorsWitness = try? JSONDecoder().decode(StarlightSurveyorsWitness.self,
                                                                                 from: data) else {
            throw WitnessFileError(number: number, file: file, reason: .malformed("unreadable"))
        }
        return witness
    }

    /// The stored witness of manifest number `number`, read with the plain decoder.
    static func witness(_ number: Int) throws -> StarlightSurveyorsWitness {
        try plainWitness(try witnessData(number), number: number)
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

    /// Integers in words: "0, 2", or "none".
    static func numbersText(_ values: [Int]) -> String {
        if values.isEmpty { return "none" }
        var words: [String] = []
        for value in values { words.append(String(value)) }
        return words.joined(separator: ", ")
    }

    /// A star's direction in words: "(460, 4, −172)".
    static func starText(_ star: StarlightSurveyorsStar) -> String { "(\(star.x), \(star.y), \(star.z))" }

    /// A lens in words: "centre (−26, −84) radius 16".
    static func lensText(_ lens: StarlightSurveyorsLens) -> String {
        "centre (\(lens.x), \(lens.y)) radius \(lens.radius)"
    }

    /// Axes in words: "x, z", or "none".
    static func axesText(_ axes: [StarlightSurveyorsAxis]) -> String {
        if axes.isEmpty { return "none" }
        let names: [String] = ["x", "y", "z"]
        var words: [String] = []
        for axis in axes { words.append(names[axis.rawValue]) }
        return words.joined(separator: ", ")
    }

    /// Pairs in words: "star 1 lens 1, star 2 lens 2" (1-based), or "none".
    static func pairsText(_ pairs: [StarlightSurveyorsPair]) -> String {
        if pairs.isEmpty { return "none" }
        var words: [String] = []
        for pair in pairs { words.append("star \(pair.star + 1) lens \(pair.lens + 1)") }
        return words.joined(separator: ", ")
    }

    /// The failures of the stars: their positions in level order ("star position"), then, with equal positions, their
    /// kinds ("star kind").
    static func starFailures(_ level: StarlightSurveyorsLevel, stored: StarlightSurveyorsLevel,
                             name: String) -> [String] {
        if level.stars.count != stored.stars.count {
            return [failure(name, "star position", "\(level.stars.count) stars, witness \(stored.stars.count)")]
        }
        for index in 0..<level.stars.count {
            let star: StarlightSurveyorsStar = level.stars[index]
            let storedStar: StarlightSurveyorsStar = stored.stars[index]
            if star.x != storedStar.x || star.y != storedStar.y || star.z != storedStar.z {
                return [failure(name, "star position", "star \(index + 1): \(starText(star)), witness "
                                    + "\(starText(storedStar))")]
            }
        }
        for index in 0..<level.stars.count where level.stars[index].kind != stored.stars[index].kind {
            return [failure(name, "star kind", "star \(index + 1): \(level.stars[index].kind.words), witness "
                                + "\(stored.stars[index].kind.words)")]
        }
        return []
    }

    /// The failure of the lenses when they differ (count or first differing lens), else nil.
    static func lensFailure(_ level: StarlightSurveyorsLevel, stored: StarlightSurveyorsLevel,
                            name: String) -> String? {
        if level.lenses == stored.lenses { return nil }
        if level.lenses.count != stored.lenses.count {
            return failure(name, "lens", "\(level.lenses.count) lenses, witness \(stored.lenses.count)")
        }
        let index: Int = firstDifference(level.lenses, stored.lenses)
        return failure(name, "lens", "lens \(index + 1): \(lensText(level.lenses[index])), witness "
                           + "\(lensText(stored.lenses[index]))")
    }

    /// The failure of the checkpoints when they differ (count or first differing checkpoint), else nil.
    static func checkpointFailure(_ level: StarlightSurveyorsLevel, stored: StarlightSurveyorsLevel,
                                  name: String) -> String? {
        if level.checkpoints == stored.checkpoints { return nil }
        if level.checkpoints.count != stored.checkpoints.count {
            return failure(name, "checkpoint", "\(level.checkpoints.count) checkpoints, witness "
                               + "\(stored.checkpoints.count)")
        }
        let index: Int = firstDifference(level.checkpoints, stored.checkpoints)
        return failure(name, "checkpoint", "checkpoint \(index + 1): \(pairsText(level.checkpoints[index])), witness "
                           + "\(pairsText(stored.checkpoints[index]))")
    }

    /// The failure of one whole-number part, else nil.
    static func valueFailure(_ value: Int, stored: Int, name: String, part: String) -> String? {
        value == stored ? nil : failure(name, part, "\(value), witness \(stored)")
    }

    /// Every disagreement of `level` with the stored level, each naming the level and the part, in this order: the id,
    /// seed and difficulty, the star positions and kinds, the lenses, the near depth, the zoom list, the starting
    /// zoom, the start angles, the turnable gimbals, the checkpoints, the action budget, the tutorial flag and the
    /// fingerprint.
    static func levelFailures(_ level: StarlightSurveyorsLevel, stored: StarlightSurveyorsLevel,
                              name: String) -> [String] {
        var found: [String] = []
        if level.id != stored.id { found.append(failure(name, "id", "\(level.id), witness \(stored.id)")) }
        if level.seed != stored.seed { found.append(failure(name, "seed", "\(level.seed), witness \(stored.seed)")) }
        if let text: String = valueFailure(level.difficulty, stored: stored.difficulty, name: name,
                                           part: "difficulty") { found.append(text) }
        found.append(contentsOf: starFailures(level, stored: stored, name: name))
        if let text: String = lensFailure(level, stored: stored, name: name) { found.append(text) }
        if let text: String = valueFailure(level.near, stored: stored.near, name: name, part: "near depth") {
            found.append(text)
        }
        if level.zooms != stored.zooms {
            found.append(failure(name, "zoom list", "\(numbersText(level.zooms)), witness "
                                    + "\(numbersText(stored.zooms))"))
        }
        if let text: String = valueFailure(level.zoom, stored: stored.zoom, name: name, part: "starting zoom") {
            found.append(text)
        }
        let start: StarlightSurveyorsPose = level.start
        let storedStart: StarlightSurveyorsPose = stored.start
        if start.x != storedStart.x || start.y != storedStart.y || start.z != storedStart.z {
            found.append(failure(name, "start angle", "\(start.x), \(start.y), \(start.z) steps, witness "
                                    + "\(storedStart.x), \(storedStart.y), \(storedStart.z)"))
        }
        if level.turnable != stored.turnable {
            found.append(failure(name, "turnable gimbals", "\(axesText(level.turnable)), witness "
                                    + "\(axesText(stored.turnable))"))
        }
        if let text: String = checkpointFailure(level, stored: stored, name: name) { found.append(text) }
        if let text: String = valueFailure(level.budget, stored: stored.budget, name: name, part: "action budget") {
            found.append(text)
        }
        if level.tutorial != stored.tutorial {
            found.append(failure(name, "tutorial flag", "\(level.tutorial), witness \(stored.tutorial)"))
        }
        if level.fingerprint != stored.fingerprint { found.append(failure(name, "level fingerprint")) }
        return found
    }

    /// The actions of `actions` before a final `commit` (every action but it).
    static func planning(_ actions: [StarlightSurveyorsAction]) -> [StarlightSurveyorsAction] {
        actions.last == .commit ? Array(actions.dropLast()) : actions
    }

    /// The turns and zooms among `actions` (the actions that spend the budget).
    static func spending(_ actions: [StarlightSurveyorsAction]) -> Int {
        var count: Int = 0
        for action in actions {
            switch action {
            case .turn, .zoom: count += 1
            case .lock, .unlock, .commit: continue
            }
        }
        return count
    }

    /// The locks among `actions`.
    static func locks(_ actions: [StarlightSurveyorsAction]) -> Int {
        var count: Int = 0
        for action in actions where action == .lock { count += 1 }
        return count
    }

    /// An action in words for messages.
    static func actionText(_ action: StarlightSurveyorsAction) -> String {
        switch action {
        case .turn(let axis, let step): return "turn \(axesText([axis])) \(step.rawValue)"
        case .zoom(let step): return "zoom \(step.rawValue)"
        case .lock: return "lock"
        case .unlock: return "unlock"
        case .commit: return "commit"
        }
    }

    /// The outcome of this file's own replay: the play with its fingerprints and digests, or the refusal.
    enum Replay {
        /// Every event and action was accepted.
        case played(play: StarlightSurveyorsPlay, fingerprints: [String], digests: [String])
        /// A stage event or an action was refused.
        case refused(StarlightSurveyorsError)
    }

    /// A fresh play of `level` (`begin`, `dismissTutorial` when the play shows the tutorial) after `actions`, each
    /// applied through `apply(_:expecting:)` with the current fingerprint: the fingerprints after `begin`, after
    /// `dismissTutorial` and after each action, and the state digest after each action; or the refusal.
    static func replay(_ level: StarlightSurveyorsLevel, _ actions: [StarlightSurveyorsAction]) -> Replay {
        var play: StarlightSurveyorsPlay = StarlightSurveyorsPlay(level: level)
        var fingerprints: [String] = []
        var digests: [String] = []
        do throws(StarlightSurveyorsError) {
            try play.handle(.begin)
            fingerprints.append(play.fingerprint)
            if play.stage == .tutorial {
                try play.handle(.dismissTutorial)
                fingerprints.append(play.fingerprint)
            }
            for action in actions {
                try play.apply(action, expecting: play.fingerprint)
                fingerprints.append(play.fingerprint)
                let position: StarlightSurveyorsPuzzle.Position = StarlightSurveyorsPuzzle.Position(
                    pose: play.pose, locks: play.locks, actionsSpent: play.actionsSpent)
                digests.append(StarlightSurveyorsWitness.digest(position))
            }
        } catch {
            return .refused(error)
        }
        return .played(play: play, fingerprints: fingerprints, digests: digests)
    }

    /// Whether `actions` replay on a fresh play of `level` to a win; a refused action is no win.
    static func replayWins(_ level: StarlightSurveyorsLevel, _ actions: [StarlightSurveyorsAction]) -> Bool {
        switch replay(level, actions) {
        case .refused: return false
        case .played(let play, _, _): return play.stage == .won
        }
    }

    /// The failures of the witness's own shape on `level`: at least one turn or zoom, then exactly one `commit` last,
    /// every action before it a turn, a zoom or a lock, exactly one lock per checkpoint.
    static func shapeFailures(_ witness: StarlightSurveyorsWitness, level: StarlightSurveyorsLevel,
                              name: String) -> [String] {
        var found: [String] = []
        let steps: [StarlightSurveyorsAction] = planning(witness.actions)
        if witness.actions.count < 2 || spending(steps) < 1 {
            found.append(failure(name, "witness action", "\(witness.actions.count) actions, "
                                    + "\(spending(steps)) turns or zooms"))
        }
        if witness.actions.last != .commit {
            found.append(failure(name, "witness action", "the last is not the commit"))
        }
        if locks(steps) != level.checkpoints.count {
            found.append(failure(name, "witness action", "\(locks(steps)) locks, \(level.checkpoints.count) "
                                    + "checkpoints"))
        }
        for index in 0..<steps.count {
            switch steps[index] {
            case .turn, .zoom, .lock: continue
            case .unlock, .commit:
                found.append(failure(name, "witness action", "action \(index + 1): \(actionText(steps[index]))"))
            }
        }
        return found
    }

    /// The failures of the replay of the witness's actions on a fresh play of `level`: a win on the final commit
    /// within the action budget, with exactly the stored digests, fingerprints and commit report.
    static func replayFailures(_ level: StarlightSurveyorsLevel, witness: StarlightSurveyorsWitness,
                               name: String) -> [String] {
        var found: [String] = []
        let steps: [StarlightSurveyorsAction] = planning(witness.actions)
        switch replay(level, witness.actions) {
        case .refused(let error):
            found.append(failure(name, "witness action", "replay refused (\(error.reasonCode))"))
        case .played(let play, let fingerprints, let digests):
            if play.stage != .won {
                let code: String = play.failure?.code ?? "none"
                found.append(failure(name, "witness action", "replay does not win (stage \(play.stage.rawValue), "
                                        + "failure \(code))"))
            }
            let spent: Int = play.actionsSpent
            if spent != spending(steps) || spent > level.budget {
                found.append(failure(name, "action budget", "spent \(spent) of \(level.budget)"))
            }
            if digests != witness.digests {
                found.append(failure(name, "per-action state digest",
                                     "digest \(firstDifference(digests, witness.digests) + 1)"))
            }
            if fingerprints != witness.fingerprints {
                found.append(failure(name, "per-action fingerprint",
                                     "fingerprint \(firstDifference(fingerprints, witness.fingerprints) + 1)"))
            }
            if play.stage == .won {
                let report: StarlightSurveyorsWitnessReport = StarlightSurveyorsWitnessReport(report: play.report)
                if report != witness.report {
                    found.append(failure(name, "commit report", "outcome \(report.outcome), "
                                            + "\(report.checkpoints.count) checkpoints, witness outcome "
                                            + "\(witness.report.outcome), \(witness.report.checkpoints.count)"))
                }
            }
        }
        return found
    }

    /// The failures of the counterexample against `level`: its depth one below the witness's turns and zooms, its
    /// `states` the last of its counts, every depth below the plan counted with at least one state, and its nearest
    /// miss replaying through the puzzle contract to an unsolved state below the plan whose loss, failure (the pose
    /// locked for the next checkpoint) and words are the stored ones.
    static func counterexampleFailures(_ level: StarlightSurveyorsLevel, witness: StarlightSurveyorsWitness,
                                       name: String) -> [String] {
        var found: [String] = []
        let counterexample: StarlightSurveyorsCounterexample = witness.counterexample
        let length: Int = spending(planning(witness.actions))
        if counterexample.depth != length - 1 {
            found.append(failure(name, "counterexample depth",
                                 "\(counterexample.depth), witness turns and zooms \(length)"))
        }
        if counterexample.countsByDepth.last != counterexample.states {
            found.append(failure(name, "counterexample states count", "\(counterexample.states), counts by depth "
                                    + "\(numbersText(counterexample.countsByDepth))"))
        }
        var empty: Bool = counterexample.countsByDepth.count != length
        for count in counterexample.countsByDepth where count < 1 { empty = true }
        if empty {
            found.append(failure(name, "counterexample counts by depth",
                                 "\(numbersText(counterexample.countsByDepth)) for length \(length)"))
        }
        let rules: StarlightSurveyorsPuzzle = StarlightSurveyorsPuzzle(level: level)
        var state: StarlightSurveyorsPuzzle.Position = rules.initialState
        var turns: Int = 0
        for move in counterexample.moves {
            guard let next: StarlightSurveyorsPuzzle.Position = rules.apply(move, to: state) else {
                found.append(failure(name, "counterexample moves", "a move the puzzle refuses"))
                return found
            }
            if move != .lock { turns += 1 }
            state = next
        }
        let locked: Int = state.locks.count
        if turns >= length || rules.isSolved(state) || locked >= level.checkpoints.count {
            found.append(failure(name, "counterexample moves", "\(turns) turns and zooms, \(locked) locks"))
            return found
        }
        if StarlightSurveyorsSolver.loss(level, locked: locked, pose: state.pose) != counterexample.nearestMiss {
            found.append(failure(name, "counterexample nearest miss", "the nearest miss loses otherwise"))
        }
        var lockedPoses: [StarlightSurveyorsPose] = state.locks
        lockedPoses.append(state.pose)
        let judged: StarlightSurveyorsReport = StarlightSurveyorsSky.report(level, pose: state.pose,
                                                                           locks: lockedPoses)
        if judged.failure != counterexample.failure {
            found.append(failure(name, "counterexample failure", "the nearest miss fails otherwise"))
        } else if level.failureDescription(counterexample.failure) != counterexample.failureWords {
            found.append(failure(name, "counterexample failure", "the words differ"))
        }
        return found
    }

    /// The failures of the solver's run against the witness: exactly the witness's actions; the counts by depth equal
    /// to the counterexample's and the difficulty's, the last equal to the counterexample's `states`; the nearest miss
    /// loss, moves and failure equal to the counterexample's; the poses settled, passing counts and work equal to the
    /// difficulty's; work within ``StarlightSurveyorsSolver/workBound``.
    static func solutionFailures(_ solution: StarlightSurveyorsSolution?, witness: StarlightSurveyorsWitness,
                                 name: String) -> [String] {
        guard let solution: StarlightSurveyorsSolution = solution else {
            return [failure(name, "plan action", "the solver finds no plan")]
        }
        var found: [String] = []
        let counterexample: StarlightSurveyorsCounterexample = witness.counterexample
        let difficulty: StarlightSurveyorsDifficulty = witness.difficulty
        if solution.actions != witness.actions {
            let action: Int = firstDifference(solution.actions, witness.actions) + 1
            found.append(failure(name, "plan action", "action \(action) of \(solution.actions.count), witness "
                                    + "\(witness.actions.count) actions"))
        }
        let length: Int = solution.length
        if length < 1 || solution.countsByDepth.count != length {
            found.append(failure(name, "counts by depth", "\(solution.countsByDepth.count) depths, length \(length)"))
        } else if solution.countsByDepth[length - 1] != counterexample.states {
            found.append(failure(name, "counterexample states count",
                                 "\(counterexample.states), solver \(solution.countsByDepth[length - 1])"))
        }
        if solution.countsByDepth != counterexample.countsByDepth {
            found.append(failure(name, "counterexample counts by depth", "\(numbersText(counterexample.countsByDepth))"
                                    + ", solver \(numbersText(solution.countsByDepth))"))
        }
        if solution.countsByDepth != difficulty.countsByDepth {
            found.append(failure(name, "difficulty counts by depth", "\(numbersText(difficulty.countsByDepth)), "
                                    + "solver \(numbersText(solution.countsByDepth))"))
        }
        if length - 1 != counterexample.depth {
            found.append(failure(name, "counterexample depth", "\(counterexample.depth), solver \(length - 1)"))
        }
        if solution.nearestMissLoss != counterexample.nearestMiss {
            found.append(failure(name, "counterexample nearest miss", "the solver's nearest miss loses otherwise"))
        }
        if solution.nearestMiss != counterexample.moves {
            found.append(failure(name, "counterexample moves", "the solver's nearest miss is reached otherwise"))
        }
        if solution.nearestMissFailure != counterexample.failure {
            found.append(failure(name, "counterexample failure", "the solver's nearest miss fails otherwise"))
        }
        if solution.posesSettled != difficulty.posesSettled {
            found.append(failure(name, "poses settled", "solver \(solution.posesSettled), witness "
                                    + "\(difficulty.posesSettled)"))
        }
        if solution.passing != difficulty.passing {
            found.append(failure(name, "passing poses", "solver \(numbersText(solution.passing)), witness "
                                    + "\(numbersText(difficulty.passing))"))
        }
        if solution.work > StarlightSurveyorsSolver.workBound {
            found.append(failure(name, "solver work",
                                 "\(solution.work) exceeds \(StarlightSurveyorsSolver.workBound)"))
        }
        if solution.work != difficulty.work {
            found.append(failure(name, "solver work", "\(solution.work), witness \(difficulty.work)"))
        }
        return found
    }

    /// Every failure of `level`, its stored `witness` and the solver's `solution` for `level`, each a string naming the
    /// level and the part; empty when the level equals the witness's level, the witness's actions replay on a fresh
    /// play to a win on exactly the final commit and not before, within the budget, with exactly its fingerprints,
    /// digests and commit report, and the solution matches the witness, its counterexample and its difficulty. The
    /// level parts come first, then the witness's actions, digests and fingerprints, then the counterexample and the
    /// solution, so an altered part is the first failure. A replay the play refuses is a failure, never a crash. Pure.
    static func failures(level: StarlightSurveyorsLevel, witness: StarlightSurveyorsWitness,
                         solution: StarlightSurveyorsSolution?) -> [String] {
        let name: String = "level \(witness.number)"
        var found: [String] = levelFailures(level, stored: witness.level, name: name)
        found.append(contentsOf: shapeFailures(witness, level: level, name: name))
        let steps: [StarlightSurveyorsAction] = planning(witness.actions)

        // Not before: no proper prefix of the actions before the commit, followed by the commit, wins.
        for count in 0..<steps.count {
            let prefix: [StarlightSurveyorsAction] = Array(steps.prefix(count)) + [StarlightSurveyorsAction.commit]
            if replayWins(level, prefix) {
                found.append(failure(name, "witness action", "the commit wins after \(count) actions"))
            }
        }
        found.append(contentsOf: replayFailures(level, witness: witness, name: name))
        found.append(contentsOf: counterexampleFailures(level, witness: witness, name: name))
        found.append(contentsOf: solutionFailures(solution, witness: witness, name: name))
        return found
    }

    // MARK: Alteration builders

    /// The editable parts of a level, rebuilt through the public level initialiser by ``build()``.
    struct LevelParts {
        /// The level the parts came from (id, seed and difficulty are kept).
        let source: StarlightSurveyorsLevel
        /// The stars in level order.
        var stars: [StarlightSurveyorsStar]
        /// The lenses in level order.
        var lenses: [StarlightSurveyorsLens]
        /// The near depth.
        var near: Int
        /// The zoom list, ascending.
        var zooms: [Int]
        /// The starting zoom.
        var zoom: Int
        /// The start angles x, y, z in steps.
        var start: (x: Int, y: Int, z: Int)
        /// The turnable gimbals, ascending.
        var turnable: [StarlightSurveyorsAxis]
        /// The checkpoints in level order.
        var checkpoints: [[StarlightSurveyorsPair]]
        /// The action budget.
        var budget: Int
        /// The tutorial flag.
        var tutorial: Bool

        /// The parts of `level`, unchanged.
        init(_ level: StarlightSurveyorsLevel) {
            source = level
            stars = level.stars
            lenses = level.lenses
            near = level.near
            zooms = level.zooms
            zoom = level.zoom
            start = (x: level.start.x, y: level.start.y, z: level.start.z)
            turnable = level.turnable
            checkpoints = level.checkpoints
            budget = level.budget
            tutorial = level.tutorial
        }

        /// The level of these parts, checked by the level rules (the "start wins" rule included).
        func build() throws(StarlightSurveyorsError) -> StarlightSurveyorsLevel {
            try StarlightSurveyorsLevel(id: source.id, seed: source.seed, difficulty: source.difficulty, stars: stars,
                                        lenses: lenses, near: near, zooms: zooms, zoom: zoom, start: start,
                                        turnable: turnable, checkpoints: checkpoints, budget: budget,
                                        tutorial: tutorial)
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

    /// The three axes in the order alterations try them (from seed mod 3, around).
    static func axisOrder() -> [StarlightSurveyorsAxis] {
        let all: [StarlightSurveyorsAxis] = StarlightSurveyorsAxis.allCases
        var axes: [StarlightSurveyorsAxis] = []
        for index in order(all.count) { axes.append(all[index]) }
        return axes
    }

    /// The first of `candidates` the level rules accept with a changed fingerprint and every part but the altered one
    /// as stored (the level's own disagreements are exactly the part and the fingerprint); when none is, the first
    /// candidate rebuilt (so the refusal is reported); with no candidate, `level` itself (reported as unchanged).
    static func firstAccepted(_ level: StarlightSurveyorsLevel,
                              _ candidates: [LevelParts]) throws(StarlightSurveyorsError) -> StarlightSurveyorsLevel {
        for parts in candidates {
            guard let copy: StarlightSurveyorsLevel = try? parts.build(), copy.fingerprint != level.fingerprint else {
                continue
            }
            if levelFailures(copy, stored: level, name: "level").count == 2 { return copy }
        }
        guard let first: LevelParts = candidates.first else { return level }
        return try first.build()
    }

    /// `star` with coordinate `coordinate` (0 x, 1 y, 2 z) moved by `delta`.
    static func moved(_ star: StarlightSurveyorsStar, coordinate: Int, delta: Int) -> StarlightSurveyorsStar {
        switch coordinate {
        case 0: return StarlightSurveyorsStar(x: star.x + delta, y: star.y, z: star.z, kind: star.kind)
        case 1: return StarlightSurveyorsStar(x: star.x, y: star.y + delta, z: star.z, kind: star.kind)
        default: return StarlightSurveyorsStar(x: star.x, y: star.y, z: star.z + delta, kind: star.kind)
        }
    }

    /// A star's position altered: each star (from seed order), each coordinate (from seed order), one more, then one
    /// less.
    static func starPositionCandidates(_ level: StarlightSurveyorsLevel) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for index in order(level.stars.count) {
            for coordinate in order(3) {
                for delta in [1, -1] {
                    var parts: LevelParts = LevelParts(level)
                    parts.stars[index] = moved(level.stars[index], coordinate: coordinate, delta: delta)
                    candidates.append(parts)
                }
            }
        }
        return candidates
    }

    /// A star's kind altered: each plain star (from seed order) made bright.
    static func starKindCandidates(_ level: StarlightSurveyorsLevel) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for index in order(level.stars.count) where level.stars[index].kind == .plain {
            let star: StarlightSurveyorsStar = level.stars[index]
            var parts: LevelParts = LevelParts(level)
            parts.stars[index] = StarlightSurveyorsStar(x: star.x, y: star.y, z: star.z, kind: .bright)
            candidates.append(parts)
        }
        return candidates
    }

    /// A lens altered: each lens (from seed order) with its centre's x, then y, one more, then one less; then each lens
    /// (from seed order) with its radius one more, then one less.
    static func lensCandidates(_ level: StarlightSurveyorsLevel) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for index in order(level.lenses.count) {
            let lens: StarlightSurveyorsLens = level.lenses[index]
            for delta in [1, -1] {
                var parts: LevelParts = LevelParts(level)
                parts.lenses[index] = StarlightSurveyorsLens(x: lens.x + delta, y: lens.y, radius: lens.radius)
                candidates.append(parts)
            }
            for delta in [1, -1] {
                var parts: LevelParts = LevelParts(level)
                parts.lenses[index] = StarlightSurveyorsLens(x: lens.x, y: lens.y + delta, radius: lens.radius)
                candidates.append(parts)
            }
        }
        for index in order(level.lenses.count) {
            let lens: StarlightSurveyorsLens = level.lenses[index]
            for delta in [1, -1] {
                var parts: LevelParts = LevelParts(level)
                parts.lenses[index] = StarlightSurveyorsLens(x: lens.x, y: lens.y, radius: lens.radius + delta)
                candidates.append(parts)
            }
        }
        return candidates
    }

    /// The near depth altered: one more, else one less.
    static func nearCandidates(_ level: StarlightSurveyorsLevel) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for delta in [1, -1] {
            var parts: LevelParts = LevelParts(level)
            parts.near += delta
            candidates.append(parts)
        }
        return candidates
    }

    /// The zoom list altered: each setting the list lacks (from seed order among the seven settings) inserted in
    /// ascending place.
    static func zoomListCandidates(_ level: StarlightSurveyorsLevel) -> [LevelParts] {
        let settings: [Int] = StarlightSurveyorsLevel.zoomSettings
        var candidates: [LevelParts] = []
        for index in order(settings.count) where !level.zooms.contains(settings[index]) {
            var parts: LevelParts = LevelParts(level)
            var zooms: [Int] = level.zooms
            zooms.append(settings[index])
            zooms.sort()
            parts.zooms = zooms
            candidates.append(parts)
        }
        return candidates
    }

    /// The starting zoom altered: each other listed setting (from seed order).
    static func startingZoomCandidates(_ level: StarlightSurveyorsLevel) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for index in order(level.zooms.count) where level.zooms[index] != level.zoom {
            var parts: LevelParts = LevelParts(level)
            parts.zoom = level.zooms[index]
            candidates.append(parts)
        }
        return candidates
    }

    /// A start angle altered: each axis (from seed order) one 5° step up, then down; x and z wrap in 0 … 71, y stays
    /// within −17 … 17.
    static func startAngleCandidates(_ level: StarlightSurveyorsLevel) -> [LevelParts] {
        let turn: Int = StarlightSurveyorsPose.stepsPerTurn
        var candidates: [LevelParts] = []
        for axis in axisOrder() {
            for delta in [1, -1] {
                var parts: LevelParts = LevelParts(level)
                switch axis {
                case .x:
                    parts.start.x = ((level.start.x + delta) % turn + turn) % turn
                case .y:
                    let tilt: Int = level.start.y + delta
                    if !StarlightSurveyorsPose.tilts.contains(tilt) { continue }
                    parts.start.y = tilt
                case .z:
                    parts.start.z = ((level.start.z + delta) % turn + turn) % turn
                }
                candidates.append(parts)
            }
        }
        return candidates
    }

    /// The turnable gimbals altered: each gimbal the level lacks (from seed order) added; then each listed gimbal
    /// (from seed order) removed.
    static func turnableCandidates(_ level: StarlightSurveyorsLevel) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for axis in axisOrder() where !level.turnable.contains(axis) {
            var parts: LevelParts = LevelParts(level)
            var axes: [StarlightSurveyorsAxis] = level.turnable
            axes.append(axis)
            axes.sort()
            parts.turnable = axes
            candidates.append(parts)
        }
        for index in order(level.turnable.count) {
            var parts: LevelParts = LevelParts(level)
            parts.turnable.remove(at: index)
            candidates.append(parts)
        }
        return candidates
    }

    /// A checkpoint altered: each checkpoint (from seed order), each pair (from seed order) with its lens replaced by
    /// each lens the checkpoint does not use (from seed order); then the last checkpoint repeated at the end (the
    /// fallback for a level whose checkpoints use every lens, as level 1's single checkpoint does).
    static func checkpointCandidates(_ level: StarlightSurveyorsLevel) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for checkpoint in order(level.checkpoints.count) {
            let pairs: [StarlightSurveyorsPair] = level.checkpoints[checkpoint]
            var used: Set<Int> = []
            for pair in pairs { used.insert(pair.lens) }
            for pairIndex in order(pairs.count) {
                for lens in order(level.lenses.count) where !used.contains(lens) {
                    var parts: LevelParts = LevelParts(level)
                    parts.checkpoints[checkpoint][pairIndex] = StarlightSurveyorsPair(star: pairs[pairIndex].star,
                                                                                      lens: lens)
                    candidates.append(parts)
                }
            }
        }
        if let last: [StarlightSurveyorsPair] = level.checkpoints.last {
            var parts: LevelParts = LevelParts(level)
            parts.checkpoints.append(last)
            candidates.append(parts)
        }
        return candidates
    }

    /// The action budget altered: one less, else one more.
    static func budgetCandidates(_ level: StarlightSurveyorsLevel) -> [LevelParts] {
        var candidates: [LevelParts] = []
        for delta in [-1, 1] {
            var parts: LevelParts = LevelParts(level)
            parts.budget += delta
            candidates.append(parts)
        }
        return candidates
    }

    /// The tutorial flag turned over.
    static func tutorialCandidates(_ level: StarlightSurveyorsLevel) -> [LevelParts] {
        var parts: LevelParts = LevelParts(level)
        parts.tutorial.toggle()
        return [parts]
    }

    /// The level altered at `part` (one of ``levelParts``).
    static func altered(_ level: StarlightSurveyorsLevel,
                        part: String) throws(StarlightSurveyorsError) -> StarlightSurveyorsLevel {
        switch part {
        case "star position": return try firstAccepted(level, starPositionCandidates(level))
        case "star kind": return try firstAccepted(level, starKindCandidates(level))
        case "lens": return try firstAccepted(level, lensCandidates(level))
        case "near depth": return try firstAccepted(level, nearCandidates(level))
        case "zoom list": return try firstAccepted(level, zoomListCandidates(level))
        case "starting zoom": return try firstAccepted(level, startingZoomCandidates(level))
        case "start angle": return try firstAccepted(level, startAngleCandidates(level))
        case "turnable gimbals": return try firstAccepted(level, turnableCandidates(level))
        case "checkpoint": return try firstAccepted(level, checkpointCandidates(level))
        case "action budget": return try firstAccepted(level, budgetCandidates(level))
        default: return try firstAccepted(level, tutorialCandidates(level))
        }
    }

    /// The eleven level parts of clarification Q2, as the checker names them.
    static let levelParts: [String] = ["star position", "star kind", "lens", "near depth", "zoom list",
                                       "starting zoom", "start angle", "turnable gimbals", "checkpoint",
                                       "action budget", "tutorial flag"]

    /// The five plan or witness kinds of clarification Q2, as the checker names them.
    static let witnessParts: [String] = ["plan action", "witness action", "per-action fingerprint",
                                         "per-action state digest", "counterexample states count"]

    /// The failures of the level alteration of `part`: those of the altered copy, or one failure naming `part` when
    /// the level rules refuse the copy, or one "unchanged" failure when the copy's fingerprint is the stored one.
    static func levelAlterationFailures(part: String, witness: StarlightSurveyorsWitness,
                                        solution: StarlightSurveyorsSolution?) -> [String] {
        let name: String = "level \(witness.number)"
        let copy: StarlightSurveyorsLevel
        do {
            copy = try altered(witness.level, part: part)
        } catch {
            return [failure(name, part, "the level rules refuse the copy: \(error.reasonCode)")]
        }
        if copy.fingerprint == witness.level.fingerprint { return ["\(name): \(part) unchanged"] }
        return failures(level: copy, witness: witness, solution: solution)
    }

    /// `text` with its first hex character changed.
    static func flipped(_ text: String) -> String {
        let first: Character = text.first ?? "0"
        return (first == "0" ? "1" : "0") + text.dropFirst()
    }

    /// The witness of manifest number `number` with one witness kind edited in its JSON tree and decoded with the
    /// plain decoder: `"witness action"` removes the final lock (so the commit fails `unfinished`),
    /// `"per-action fingerprint"` and `"per-action state digest"` change the first hex character of the middle entry,
    /// `"counterexample states count"` adds one to the counterexample's `states`.
    static func editedWitness(_ number: Int, part: String) throws -> StarlightSurveyorsWitness {
        let data: Data = try witnessData(number)
        guard var tree: [String: Any] = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw WitnessFileError(number: number, file: fileName(number), reason: .malformed("unreadable"))
        }
        switch part {
        case "witness action":
            var actions: [Any] = tree["actions"] as? [Any] ?? []
            var lastLock: Int = -1
            for index in 0..<actions.count {
                if let action: [String: Any] = actions[index] as? [String: Any], action["lock"] != nil {
                    lastLock = index
                }
            }
            if lastLock >= 0 { actions.remove(at: lastLock) }
            tree["actions"] = actions
        case "per-action fingerprint":
            var fingerprints: [String] = tree["fingerprints"] as? [String] ?? []
            if !fingerprints.isEmpty {
                fingerprints[fingerprints.count / 2] = flipped(fingerprints[fingerprints.count / 2])
            }
            tree["fingerprints"] = fingerprints
        case "per-action state digest":
            var digests: [String] = tree["digests"] as? [String] ?? []
            if !digests.isEmpty { digests[digests.count / 2] = flipped(digests[digests.count / 2]) }
            tree["digests"] = digests
        default:
            var counterexample: [String: Any] = tree["counterexample"] as? [String: Any] ?? [:]
            let states: Int = counterexample["states"] as? Int ?? 0
            counterexample["states"] = states + 1
            tree["counterexample"] = counterexample
        }
        let edited: Data = try JSONSerialization.data(withJSONObject: tree, options: [.sortedKeys])
        return try plainWitness(edited, number: number)
    }

    /// The solution with its first move replaced by another legal move from the start (from seed order), its actions
    /// rebuilt from the moves (`StarlightSurveyorsSolver.actions`).
    static func planAltered(_ solution: StarlightSurveyorsSolution,
                            level: StarlightSurveyorsLevel) -> StarlightSurveyorsSolution? {
        guard let first: StarlightSurveyorsMove = solution.moves.first else { return nil }
        let puzzle: StarlightSurveyorsPuzzle = StarlightSurveyorsPuzzle(level: level)
        let moves: [StarlightSurveyorsMove] = puzzle.moves(in: puzzle.initialState)
        var replacement: StarlightSurveyorsMove?
        for index in order(moves.count) where replacement == nil && moves[index] != first {
            replacement = moves[index]
        }
        guard let replacement: StarlightSurveyorsMove = replacement else { return nil }
        var altered: [StarlightSurveyorsMove] = solution.moves
        altered[0] = replacement
        return StarlightSurveyorsSolution(moves: altered, actions: StarlightSurveyorsSolver.actions(altered),
                                          work: solution.work, countsByDepth: solution.countsByDepth,
                                          posesSettled: solution.posesSettled, passing: solution.passing,
                                          nearestMissLoss: solution.nearestMissLoss,
                                          nearestMiss: solution.nearestMiss,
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

    /// Checks level `number`: the generated level (`StarlightSurveyorsExperienceCore.generated(number:)`) equals the
    /// witness's, the solver, run on it at the band's plan length, matches the witness, and the checker finds no
    /// failure; the fresh play of the experience core (`freshPlay(of:)`) starts from the witness's fingerprint after
    /// `begin` (and the tutorial's dismissal on levels 1 … 3). A witness that cannot be read is an issue naming the
    /// level, the file and the decoder's reason; a nil search is an issue naming the level.
    static func check(number: Int) throws {
        let entry: StarlightSurveyorsManifestEntry = StarlightSurveyorsManifest.entries[number - 1]
        let witness: StarlightSurveyorsWitness
        do {
            witness = try Self.witness(number)
        } catch let error as WitnessFileError {
            Issue.record(Comment(rawValue: error.description))
            return
        }
        #expect(entry.number == number, "level \(number): manifest entry \(entry.number)")
        #expect(witness.number == number, "level \(number): witness number \(witness.number)")
        let index: Int = StarlightSurveyorsExperienceCore.certifiedCandidates[number - 1]
        #expect(index == witness.skipped, "level \(number): certified candidate \(index), witness \(witness.skipped)")
        let generated: StarlightSurveyorsGeneratedLevel = try StarlightSurveyorsExperienceCore.generated(number: number)
        let level: StarlightSurveyorsLevel = generated.level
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
        let fresh: StarlightSurveyorsPlay = try StarlightSurveyorsExperienceCore.freshPlay(of: level)
        #expect(fresh.stage == .playing, "level \(number): fresh play stage \(fresh.stage.rawValue)")
        if tutorialCount < witness.fingerprints.count {
            #expect(fresh.fingerprint == witness.fingerprints[tutorialCount],
                    "level \(number): fresh play fingerprint differs from the witness's")
        }
        let band: Int = StarlightSurveyorsProgress.band(of: number)
        #expect(band == entry.band, "level \(number): band \(band), manifest band \(entry.band)")
        let length: Int = StarlightSurveyorsBandProfile.band(band).plan
        #expect(length == band + 2, "level \(number): plan length \(length) for band \(band)")
        let solution: StarlightSurveyorsSolution? = StarlightSurveyorsSolver.solve(level, maxDepth: length)
        #expect(solution != nil, "level \(number): the solver finds no plan within \(length) turns and zooms")
        let found: [String] = failures(level: level, witness: witness, solution: solution)
        #expect(found.isEmpty, Comment(rawValue: found.joined(separator: "; ")))
        guard let solution: StarlightSurveyorsSolution = solution else { return }
        #expect(solution.work <= StarlightSurveyorsSolver.workBound, "level \(number): solver work above bound")
        #expect(solution.length == length, "level \(number): plan length \(solution.length), band length \(length)")
        #expect(solution == generated.solution, "level \(number): the solver's run differs from the certified one")
        #expect(StarlightSurveyorsDifficulty(level: level, solution: solution) == witness.difficulty,
                "level \(number): difficulty differs")
    }
}

@Suite struct StarlightSurveyorsRegressionSolverTests {
    /// The levels altered: level 1 (band 1, a tutorial level), level 41 (band 3) and level 81 (band 5).
    static let alteredNumbers: [Int] = [1, 41, 81]

    /// Checks level `index + 1` of group `group` (levels 10·(group − 1) + 1 … 10·group).
    static func check(group: Int, index: Int) throws {
        #expect(index >= 0 && index < 10, "group \(group): index \(index)")
        try StarlightSurveyorsRegressionSolverCheck.check(number: (group - 1) * 10 + index + 1)
    }

    // MARK: The regression, ten parameterized tests of 10 levels (FR-R02G2508-001; SC-R02G2508-001; Q1)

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

    // MARK: Unreadable witnesses (FR-R02G2508-001, 007; Q1)

    /// A missing witness file fails naming the level, the file and the decoder's `malformed` reason; a newer schema
    /// fails naming `newerSchema`; neither is skipped.
    @Test func anUnreadableWitnessIsNamed() throws {
        var missing: String = "(none)"
        do {
            _ = try StarlightSurveyorsRegressionSolverCheck.witness(101)
        } catch let error as StarlightSurveyorsRegressionSolverCheck.WitnessFileError {
            missing = error.description
        }
        #expect(missing == "level 101: witness file 101.witness.json refused: r02-g25.malformed (unreadable)",
                "missing witness: \(missing)")

        let data: Data = try StarlightSurveyorsRegressionSolverCheck.witnessData(1)
        guard var tree: [String: Any] = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            Issue.record("level 1: the witness is not a JSON object")
            return
        }
        tree["schema"] = StarlightSurveyorsWitness.schema + 1
        let newer: Data = try JSONSerialization.data(withJSONObject: tree, options: [.sortedKeys])
        var refused: String = "(none)"
        do {
            _ = try StarlightSurveyorsRegressionSolverCheck.plainWitness(newer, number: 1)
        } catch let error as StarlightSurveyorsRegressionSolverCheck.WitnessFileError {
            refused = error.description
        }
        #expect(refused == "level 1: witness file 001.witness.json refused: r02-g25.newer-schema (schema 2)",
                "newer schema: \(refused)")

        var damaged: String = "(none)"
        do {
            _ = try StarlightSurveyorsRegressionSolverCheck.plainWitness(Data("{".utf8), number: 1)
        } catch let error as StarlightSurveyorsRegressionSolverCheck.WitnessFileError {
            damaged = error.description
        }
        #expect(damaged.hasPrefix("level 1: witness file 001.witness.json refused: r02-g25.malformed"),
                "damaged JSON: \(damaged)")
    }

    // MARK: Alterations (FR-R02G2508-002; SC-R02G2508-002; clarification Q2)

    /// The unaltered level, witness and plan give no failure, so every failure found below is the alteration's.
    @Test(arguments: alteredNumbers) func theUnalteredInputPasses(number: Int) throws {
        let generated: StarlightSurveyorsGeneratedLevel = try StarlightSurveyorsExperienceCore.generated(number: number)
        let witness: StarlightSurveyorsWitness = try StarlightSurveyorsRegressionSolverCheck.witness(number)
        let found: [String] = StarlightSurveyorsRegressionSolverCheck.failures(level: generated.level, witness: witness,
                                                                               solution: generated.solution)
        #expect(found.isEmpty, "level \(number): \(found.joined(separator: "; "))")
    }

    /// Level alterations: a star's position, a star's kind, a lens, the near depth, the zoom list, the starting zoom, a
    /// start angle, the turnable gimbals, a checkpoint, the action budget or the tutorial flag, each rebuilt through
    /// the level initialiser and named first. The level is compared first, so the unaltered solution is passed and no
    /// altered level is solved.
    @Test(arguments: alteredNumbers) func levelAlterationsAreNamed(number: Int) throws {
        let generated: StarlightSurveyorsGeneratedLevel = try StarlightSurveyorsExperienceCore.generated(number: number)
        let witness: StarlightSurveyorsWitness = try StarlightSurveyorsRegressionSolverCheck.witness(number)
        var checked: Int = 0
        for part in StarlightSurveyorsRegressionSolverCheck.levelParts {
            let found: [String] = StarlightSurveyorsRegressionSolverCheck.levelAlterationFailures(
                part: part, witness: witness, solution: generated.solution)
            StarlightSurveyorsRegressionSolverCheck.expectNamed(found, number: number, part: part)
            #expect(!(found.first ?? "").contains("refuse"),
                    "level \(number) alteration \(part): no accepted copy (\(found.first ?? "(none)"))")
            checked += 1
        }
        #expect(checked == 11, "level \(number): \(checked) level alterations, expected 11")
    }

    /// Each level alteration changes exactly its part and keeps every other part: the checker finds the part and the
    /// level fingerprint, nothing else.
    @Test(arguments: alteredNumbers) func theLevelAlterationsTouchOnePart(number: Int) throws {
        let witness: StarlightSurveyorsWitness = try StarlightSurveyorsRegressionSolverCheck.witness(number)
        let stored: StarlightSurveyorsLevel = witness.level
        for part in StarlightSurveyorsRegressionSolverCheck.levelParts {
            let copy: StarlightSurveyorsLevel = try StarlightSurveyorsRegressionSolverCheck.altered(stored, part: part)
            let differing: [String] = StarlightSurveyorsRegressionSolverCheck.levelFailures(copy, stored: stored,
                                                                                          name: "level \(number)")
            #expect(differing.count == 2, "level \(number) alteration \(part): \(differing.joined(separator: "; "))")
            #expect((differing.first ?? "").hasPrefix("level \(number): \(part) differs"),
                    "level \(number) alteration \(part): \(differing.first ?? "(none)")")
            #expect(differing.last == "level \(number): level fingerprint differs",
                    "level \(number) alteration \(part): \(differing.last ?? "(none)")")
        }
    }

    /// Level 1's checkpoint uses its only lens, so its checkpoint alteration is the fallback: the last checkpoint
    /// repeated, reported as "2 checkpoints, witness 1".
    @Test func levelOneUsesTheCheckpointFallback() throws {
        let witness: StarlightSurveyorsWitness = try StarlightSurveyorsRegressionSolverCheck.witness(1)
        let copy: StarlightSurveyorsLevel = try StarlightSurveyorsRegressionSolverCheck.altered(witness.level,
                                                                                               part: "checkpoint")
        let differing: [String] = StarlightSurveyorsRegressionSolverCheck.levelFailures(copy, stored: witness.level,
                                                                                      name: "level 1")
        #expect(differing.first == "level 1: checkpoint differs (2 checkpoints, witness 1)",
                "level 1 checkpoint alteration: \(differing.first ?? "(none)")")
    }

    /// The plan alteration: the solver's plan with its first move replaced by another legal move.
    @Test(arguments: alteredNumbers) func planActionAlterationIsNamed(number: Int) throws {
        let generated: StarlightSurveyorsGeneratedLevel = try StarlightSurveyorsExperienceCore.generated(number: number)
        let witness: StarlightSurveyorsWitness = try StarlightSurveyorsRegressionSolverCheck.witness(number)
        let copy: StarlightSurveyorsSolution? = StarlightSurveyorsRegressionSolverCheck.planAltered(
            generated.solution, level: generated.level)
        #expect(copy != nil, "level \(number): the plan has no move to alter")
        guard let copy: StarlightSurveyorsSolution = copy else { return }
        #expect(copy.actions != generated.solution.actions, "level \(number): plan unchanged")
        let found: [String] = StarlightSurveyorsRegressionSolverCheck.failures(level: generated.level, witness: witness,
                                                                               solution: copy)
        StarlightSurveyorsRegressionSolverCheck.expectNamed(found, number: number, part: "plan action")
    }

    /// Witness alterations, each edited in the JSON tree and decoded with the plain decoder: the final lock removed
    /// (the commit fails `unfinished`), a per-action fingerprint, a per-action state digest and the counterexample's
    /// `states` count.
    @Test(arguments: alteredNumbers) func witnessAlterationsAreNamed(number: Int) throws {
        let generated: StarlightSurveyorsGeneratedLevel = try StarlightSurveyorsExperienceCore.generated(number: number)
        let level: StarlightSurveyorsLevel = generated.level
        let witness: StarlightSurveyorsWitness = try StarlightSurveyorsRegressionSolverCheck.witness(number)
        let parts: [String] = ["witness action", "per-action fingerprint", "per-action state digest",
                               "counterexample states count"]
        for part in parts {
            let copy: StarlightSurveyorsWitness = try StarlightSurveyorsRegressionSolverCheck.editedWitness(number,
                                                                                                         part: part)
            #expect(copy != witness, "level \(number) alteration \(part): unchanged")
            let found: [String] = StarlightSurveyorsRegressionSolverCheck.failures(level: level, witness: copy,
                                                                                   solution: generated.solution)
            StarlightSurveyorsRegressionSolverCheck.expectNamed(found, number: number, part: part)
        }

        // The final lock removed: the replay commits with a checkpoint unlocked and fails `unfinished`.
        let unlocked: StarlightSurveyorsWitness = try StarlightSurveyorsRegressionSolverCheck.editedWitness(
            number, part: "witness action")
        #expect(unlocked.actions.count == witness.actions.count - 1, "level \(number): no lock removed")
        switch StarlightSurveyorsRegressionSolverCheck.replay(level, unlocked.actions) {
        case .refused(let error):
            Issue.record("level \(number): the replay without the final lock is refused (\(error.reasonCode))")
        case .played(let play, _, _):
            #expect(play.stage == .failed, "level \(number): stage \(play.stage.rawValue) without the final lock")
            #expect(play.failure?.code == "unfinished",
                    "level \(number): failure \(play.failure?.code ?? "none") without the final lock")
        }
    }

    /// The alteration kinds of clarification Q2: the eleven level parts and the five plan or witness kinds, sixteen,
    /// each named once.
    @Test func everyAlterationKindIsNamed() {
        let levelParts: [String] = StarlightSurveyorsRegressionSolverCheck.levelParts
        let witnessParts: [String] = StarlightSurveyorsRegressionSolverCheck.witnessParts
        #expect(levelParts.count == 11, "\(levelParts.count) level parts")
        #expect(witnessParts.count == 5, "\(witnessParts.count) plan or witness kinds")
        let all: [String] = levelParts + witnessParts
        #expect(all.count == 16, "\(all.count) alteration kinds")
        #expect(Set(all).count == all.count, "an alteration kind is named twice")
    }
}
