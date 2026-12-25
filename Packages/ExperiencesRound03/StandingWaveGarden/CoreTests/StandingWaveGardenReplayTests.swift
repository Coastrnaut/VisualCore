// StandingWaveGardenReplayTests — feature R03-G10-02 T-R03G1002-007 and T-R03G1002-009 (agent B) (User Stories 3, 4
// and 5; FR-R03G1002-009, 010, 012; SC-R03G1002-004 … 007; research W6 … W9;
// contracts/standing-wave-garden-solver.md). The public checks of Standing Wave Garden's solver output, the replay
// digest and the shared pipeline:
// - Certificates: every certificate of the small levels (the R03-G10-01 fixtures of at most 4,096 settings, so
//   r03-g10-cx-one-mode and r03-g10-cx-thorn included, and `GardenSolverFixtures.smallLevels()`) is accepted by
//   `verifyCertificate`, which returns the count of the solver suite's brute force (`GardenSolverFixtures.brute`,
//   `physicalJudge` only, never the solver); the listed solutions equal the brute force's. fx-small is unique (1),
//   swg-rest has 2 solutions, the two counterexamples 0. Refused: wrong domain sizes (size), a dead end that some
//   completion solves (notViolated, at the root and in place of every listed solution under every constraint number),
//   a removed entry (gap), a repeated entry (overlap), and listed solutions that do not solve (notSolved).
// - Contrast: every reported contrast is listed by `moves(in:)`, accepted by `apply`, does not solve, and its reason
//   equals `physicalJudge` of its setting; where witness moves + 1 ≤ budget and the level is not
//   `certifiedImpossible`, the witness actions, the contrast as one action and a commit give exactly
//   `failedCommit(reason)`. On fx-small the contrast is bed0.mode +1 with seedOutsideSocket(seed: 0, height: 18);
//   swg-still (no adjustable dial) reports none; no contrast is a wall step past an end (swg-narrow's and
//   r03-g10-cx-one-mode-tuned's targets hold walls at an end of their lists).
// - Witness checks: `verify` is true for every witness within budget; false for a dropped move, a target off by one
//   wall position, a witness needing more moves than the budget (fx-small with budget 3) and a
//   `certifiedImpossible` level; false for five moves where four suffice, though the play solves. `actions(for:)`
//   gives the stated list.
// - Replay digest: a fixed 20-action list on r03-g10-fx-small (steps, a refused unknown control, a stale tick, a wall
//   stop, undo, redo, restart, commits) has a pinned digest (RECORD rule); it equals `FingerprintChain.digest` of the
//   fingerprints collected here; one changed action changes it.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness moves (minLength 1, maxLength = move
//   count, nodeBudget 1,000,000) gives `valid` with shortest equal to the move count on every small unique level, at
//   least 5; `pipelineParts` gives (moves, moveCount, work).
//
// Pinning rule (tasks.md): while `pinnedDigest` is empty the digest test prints the computed digest and records an
// issue ("RECORD: pin …"); the lead pins the value after two agreeing host runs.
//
// Levels defined here: fx-small with budget 3 (swg-r-tight; its witness needs 4 moves) and fx-small marked
// `certifiedImpossible` (swg-r-marked), both through `StandingWaveGardenLevelTests.base(...)`. The brute force and the
// move builders are the solver suite's (`GardenSolverFixtures`); none is written here.
// Explicit types, plain loops; no mutating call inside an expectation.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import StandingWaveGardenCore

@Suite struct StandingWaveGardenReplayTests {
    typealias Level = StandingWaveGardenLevel
    typealias Field = StandingWaveGardenField
    typealias Puzzle = StandingWaveGardenPuzzle
    typealias Move = StandingWaveGardenPuzzle.Move
    typealias Play = StandingWaveGardenPlay
    typealias Action = StandingWaveGardenAction
    typealias Reason = ActionRejected.Reason
    typealias Replay = StandingWaveGardenReplay
    typealias Solver = StandingWaveGardenSolver
    typealias GF = GardenFixtures
    typealias LT = StandingWaveGardenLevelTests
    typealias SF = GardenSolverFixtures

    /// The pinned digest of ``script()`` on r03-g10-fx-small. Empty until the lead pins the value printed by two
    /// agreeing host runs (T-R03G1002-009); the simulators must reproduce it.
    static let pinnedDigest: String = "a3d405545c354ca3a9f0cabceed899b47753a0f416c6472981e800ca65ad047a"

    /// The most settings a small level may have here.
    static let settingLimit: Int = 4_096

    // MARK: - Levels

    /// fx-small with budget 3: its witness needs 4 moves, so the play refuses the fourth step.
    static func tight(budget: Int = 3) throws -> Level {
        try LT.base(id: "swg-r-tight", budget: budget)
    }

    /// fx-small marked `certifiedImpossible`: physically solvable, but every commit ends `impossible`.
    static func marked() throws -> Level {
        try LT.base(id: "swg-r-marked", certifiedImpossible: true)
    }

    /// The small levels: the R03-G10-01 fixtures of at most ``settingLimit`` settings (all but swg-four), then the
    /// solver suite's small levels whose ids are not already listed.
    static func smallLevels() throws -> [Level] {
        var result: [Level] = []
        var seen: Set<String> = []
        let fixtures: [Level] = try GF.fixtures()
        for index in 0..<fixtures.count where GF.settingCounts[index] <= Self.settingLimit {
            result.append(fixtures[index])
            seen.insert(fixtures[index].id)
        }
        for level in try SF.smallLevels() where !seen.contains(level.id) {
            result.append(level)
            seen.insert(level.id)
        }
        return result
    }

    // MARK: - Helpers

    /// The solving domain index vectors of `level` (odometer order) by the solver suite's one brute force.
    static func bruteSolutions(_ level: Level) -> [[Int]] {
        SF.brute(level, start: level.startSetting).solutions
    }

    /// The domain size of every variable, written out here.
    static func sizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        for dial in Field.variables(level) { result.append(Field.domain(level, dial).count) }
        return result
    }

    /// Every index vector of `sizes` in odometer order (last index fastest); [[]] for no sizes.
    static func vectors(_ sizes: [Int]) -> [[Int]] {
        var result: [[Int]] = []
        var current: [Int] = Array(repeating: 0, count: sizes.count)
        while true {
            result.append(current)
            var position: Int = sizes.count - 1
            while position >= 0 {
                current[position] += 1
                if current[position] < sizes[position] { break }
                current[position] = 0
                position -= 1
            }
            if position < 0 { return result }
        }
    }

    /// The solver's witness (solved or trivial, else nil) and certificate (of the witness or an unsolvable result).
    static func outcome(_ level: Level) throws -> (witness: GardenWitness?, certificate: ProductRefutation?) {
        let result: GardenSolverResult = try Solver.solve(level)
        switch result {
        case .solved(let found), .trivial(let found):
            return (witness: found, certificate: found.certificate)
        case .unsolvable(_, let certificate):
            return (witness: nil, certificate: certificate)
        case .undecided:
            return (witness: nil, certificate: nil)
        }
    }

    /// The solver's witness of `level`, or nil.
    static func witness(_ level: Level) throws -> GardenWitness? {
        try outcome(level).witness
    }

    /// The solver's certificate of `level`, or nil.
    static func certificate(_ level: Level) throws -> ProductRefutation? {
        try outcome(level).certificate
    }

    /// `witness` with its target and moves replaced, every other field kept.
    static func rebuilt(_ witness: GardenWitness, target: GardenSetting, moves: [Move]) -> GardenWitness {
        GardenWitness(target: target, moves: moves, changedVariables: witness.changedVariables,
                      solutionCount: witness.solutionCount, work: witness.work, contrast: witness.contrast,
                      certificate: witness.certificate, contradictsFlag: witness.contradictsFlag)
    }

    /// A hand-made witness of `moves` to `target` (no contrast, no certificate).
    static func handWitness(target: GardenSetting, moves: [Move]) -> GardenWitness {
        GardenWitness(target: target, moves: moves, changedVariables: 0, solutionCount: 1, work: 1, contrast: nil,
                      certificate: nil, contradictsFlag: false)
    }

    /// The refusal of `certificate` for `level`, or nil when it is accepted.
    static func refusal(_ level: Level, _ certificate: ProductRefutation) -> RefutationError? {
        do {
            _ = try Replay.verifyCertificate(level, certificate)
            return nil
        } catch {
            return error
        }
    }

    /// The index and setting of the first listed solution of `certificate`, or nil.
    static func firstSolution(_ certificate: ProductRefutation) -> (index: Int, setting: [Int])? {
        for (position, entry) in certificate.entries.enumerated() {
            if case .solution(let found) = entry { return (index: position, setting: found) }
        }
        return nil
    }

    /// The index and prefix of the first dead end of `certificate`, or nil.
    static func firstDeadEnd(_ certificate: ProductRefutation) -> (index: Int, prefix: [Int])? {
        for (position, entry) in certificate.entries.enumerated() {
            if case .deadEnd(let found, _) = entry { return (index: position, prefix: found) }
        }
        return nil
    }

    /// The fx-small witness of acceptance scenario 1: bed0.mode −1, wall0.position +1, wall1.position +1,
    /// bed2.mode +1.
    static func smallMoves() -> [Move] {
        [SF.mode(0, -1), SF.wall(0, 1), SF.wall(1, 1), SF.mode(2, 1)]
    }

    // MARK: - Certificates (T-R03G1002-007, SC-R03G1002-004)

    @Test func certificatesProveTheBruteForceCount() throws {
        var checked: Int = 0
        var unique: Int = 0
        var multiple: Int = 0
        var none: Int = 0
        for level in try Self.smallLevels() {
            let expected: [[Int]] = Self.bruteSolutions(level)
            let found: (witness: GardenWitness?, certificate: ProductRefutation?) = try Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == expected.count, "\(level.id): proven count")
            #expect(certificate.solutions == expected, "\(level.id): listed solutions")
            #expect(certificate.domainSizes == Self.sizes(level), "\(level.id): domain sizes")
            #expect(Replay.domainSizes(level) == Self.sizes(level), "\(level.id): replay domain sizes")
            if let witness = found.witness {
                #expect(witness.solutionCount == expected.count, "\(level.id): solution count")
                #expect(witness.isUnique == (expected.count == 1), "\(level.id): uniqueness")
            } else {
                #expect(expected.isEmpty, "\(level.id): no witness only when nothing solves")
            }
            if proven == 0 { none += 1 }
            if proven == 1 { unique += 1 }
            if proven >= 2 { multiple += 1 }
            checked += 1
        }
        // The nine fixtures of at most 4,096 settings, then the solver suite's small levels not among them.
        #expect(checked >= 20)
        #expect(unique >= 6)
        #expect(multiple >= 1)
        #expect(none >= 2)
    }

    @Test func uniqueMultiAndImpossibleLevelsAreProven() throws {
        let cases: [(Level, Int)] = [
            (try GF.fxSmall(), 1), (try GF.rest(), 2), (try GF.still(), 1), (try GF.cxOneModeTuned(), 1),
            (try GF.trough(), 1), (try GF.narrow(), 1), (try GF.three(), 1),
            (try GF.cxOneMode(), 0), (try GF.cxThorn(), 0),
        ]
        for (level, count) in cases {
            #expect(Self.bruteSolutions(level).count == count, "\(level.id): brute force")
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == count, "\(level.id)")
        }
        // fx-small: variables (bed0.mode, wall0.position, bed1.mode, wall1.position, bed2.mode); walls 9, 17 are
        // indices 3 and 3, modes 3, 1, 2 indices 2, 0, 1.
        let small: ProductRefutation? = try Self.certificate(try GF.fxSmall())
        let smallExpected: [[Int]] = [[2, 3, 0, 3, 1]]
        #expect(small?.solutions == smallExpected)
        // swg-rest: variables (bed0.mode, wall0.position, bed1.mode); wall 10 with modes 2, 2 and 4, 2.
        let rest: ProductRefutation? = try Self.certificate(try GF.rest())
        let restExpected: [[Int]] = [[1, 2, 1], [3, 2, 1]]
        #expect(rest?.solutions == restExpected)
        // Counterexamples 1 and 3 are unsolvable, never a witness; their certificates prove the flag honest.
        for level in [try GF.cxOneMode(), try GF.cxThorn()] {
            let result: GardenSolverResult = try Solver.solve(level)
            if case .unsolvable = result {} else { Issue.record("\(level.id) must be unsolvable, got \(result)") }
            #expect(level.certifiedImpossible, "\(level.id) carries the flag")
        }
        let oneModeSizes: [Int] = [5, 2]
        #expect(Self.sizes(try GF.cxOneMode()) == oneModeSizes, "wall0 of 4 … 8, bed1 of 1, 2; bed0 fixed")
    }

    @Test func wrongDomainSizesAreRefused() throws {
        let small: Level = try GF.fxSmall()
        guard let certificate = try Self.certificate(small), let other = try Self.certificate(try GF.cxOneMode())
        else {
            Issue.record("no certificate")
            return
        }
        // Another level's certificate.
        let error: RefutationError? = Self.refusal(small, other)
        if case .size = error {} else { Issue.record("expected a size refusal, got \(String(describing: error))") }
        #expect(error?.reasonCode == "vc.refutation.size")
        // One variable more, and bed2's mode ring one shorter.
        let extra: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes + [1],
                                                         entries: certificate.entries)
        if case .size = Self.refusal(small, extra) {} else { Issue.record("expected a size refusal (extra)") }
        var shorter: [Int] = certificate.domainSizes
        shorter[shorter.count - 1] -= 1
        let short: ProductRefutation = ProductRefutation(domainSizes: shorter, entries: certificate.entries)
        if case .size = Self.refusal(small, short) {} else { Issue.record("expected a size refusal (short)") }
    }

    @Test func deadEndThatSomeCompletionSolvesIsRefused() throws {
        // The root of fx-small: no dial decided, so no seed's height is exact, and the completion (9, 17; 3, 1, 2)
        // solves, so no constraint is violated there.
        let small: Level = try GF.fxSmall()
        let sizes: [Int] = Self.sizes(small)
        for constraint in -1...Field.constraintCount(small) {
            let root: ProductRefutation = ProductRefutation(domainSizes: sizes, entries: [.deadEnd(
                prefix: [], constraint: constraint)])
            let error: RefutationError? = Self.refusal(small, root)
            #expect(error == RefutationError.notViolated(entry: 0), "root, constraint \(constraint)")
            #expect(error?.reasonCode == "vc.refutation.notViolated")
        }
    }

    @Test func deadEndHidingASolutionIsRefused() throws {
        var tampered: Int = 0
        for level in [try GF.fxSmall(), try GF.rest(), try GF.cxOneModeTuned()] {
            guard let certificate = try Self.certificate(level), let listed = Self.firstSolution(certificate) else {
                Issue.record("\(level.id): no certificate with a listed solution")
                continue
            }
            for constraint in -1...Field.constraintCount(level) {
                var entries: [RefutationEntry] = certificate.entries
                entries[listed.index] = .deadEnd(prefix: listed.setting, constraint: constraint)
                let changed: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes,
                                                                   entries: entries)
                #expect(Self.refusal(level, changed) == RefutationError.notViolated(entry: listed.index),
                        "\(level.id): constraint \(constraint)")
                tampered += 1
            }
        }
        #expect(tampered >= 12)
    }

    @Test func gapIsRefused() throws {
        var checked: Int = 0
        for level in [try GF.fxSmall(), try GF.cxThorn(), try GF.rest()] {
            guard let certificate = try Self.certificate(level), certificate.entries.count >= 3 else {
                Issue.record("\(level.id): a certificate of at least 3 entries")
                continue
            }
            var entries: [RefutationEntry] = certificate.entries
            entries.remove(at: 1)
            let error: RefutationError? = Self.refusal(
                level, ProductRefutation(domainSizes: certificate.domainSizes, entries: entries))
            #expect(error == RefutationError.gap(entry: 1), "\(level.id)")
            #expect(error?.reasonCode == "vc.refutation.gap")
            checked += 1
        }
        #expect(checked == 3)
    }

    @Test func overlapIsRefused() throws {
        var checked: Int = 0
        for level in [try GF.fxSmall(), try GF.cxThorn(), try GF.rest()] {
            guard let certificate = try Self.certificate(level), certificate.entries.count >= 3 else {
                Issue.record("\(level.id): a certificate of at least 3 entries")
                continue
            }
            var entries: [RefutationEntry] = certificate.entries
            entries.insert(entries[1], at: 2)
            let error: RefutationError? = Self.refusal(
                level, ProductRefutation(domainSizes: certificate.domainSizes, entries: entries))
            #expect(error == RefutationError.overlap(entry: 2), "\(level.id)")
            #expect(error?.reasonCode == "vc.refutation.overlap")
            checked += 1
        }
        #expect(checked == 3)
    }

    @Test func listedSolutionsThatDoNotSolveAreRefused() throws {
        // The first dead end expanded into listed settings, none of which solves: the first is refused.
        var checked: Int = 0
        for level in [try GF.fxSmall(), try GF.cxThorn(), try GF.cxOneMode()] {
            guard let certificate = try Self.certificate(level), let dead = Self.firstDeadEnd(certificate) else {
                Issue.record("\(level.id): a certificate with a dead end")
                continue
            }
            var tail: [Int] = []
            for position in dead.prefix.count..<certificate.domainSizes.count {
                tail.append(certificate.domainSizes[position])
            }
            var entries: [RefutationEntry] = certificate.entries
            entries.remove(at: dead.index)
            var insert: Int = dead.index
            for rest in Self.vectors(tail) {
                entries.insert(.solution(dead.prefix + rest), at: insert)
                insert += 1
            }
            let error: RefutationError? = Self.refusal(
                level, ProductRefutation(domainSizes: certificate.domainSizes, entries: entries))
            #expect(error == RefutationError.notSolved(entry: dead.index), "\(level.id)")
            #expect(error?.reasonCode == "vc.refutation.notSolved")
            checked += 1
        }
        #expect(checked == 3)
    }

    // MARK: - Contrast (T-R03G1002-007, SC-R03G1002-005)

    @Test func contrastIsAFailingMoveWithThePhysicalReason() throws {
        var contrasts: Int = 0
        var failed: Int = 0
        for level in try Self.smallLevels() {
            guard let found = try Self.witness(level) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            guard let contrast = found.contrast else {
                // No contrast: every accepted move from the target still solves.
                for move in puzzle.moves(in: found.target) {
                    guard let next = puzzle.apply(move, to: found.target) else { continue }
                    #expect(Field.physicalJudge(level, next) == .solved, "\(level.id): \(move) still solves")
                }
                continue
            }
            let listed: [Move] = puzzle.moves(in: found.target)
            #expect(listed.contains(contrast.move), "\(level.id): the contrast is a listed move")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is accepted by apply")
                continue
            }
            let judged: GardenJudgement = Field.physicalJudge(level, moved)
            #expect(judged != .solved, "\(level.id): the contrast does not solve")
            #expect(judged == contrast.reason, "\(level.id): reason of the physical judgement")
            contrasts += 1
            var actions: [Action] = Replay.actions(for: found)
            actions.removeLast()
            let n: Int = actions.count
            actions.append(Replay.action(contrast.move, tick: n + 1))
            actions.append(.commit(tick: n + 2))
            var play: Play = Play(level: level)
            var refused: Int = 0
            for action in actions {
                if case .failure = play.apply(action) { refused += 1 }
            }
            if found.moveCount + 1 <= level.budget && !level.certifiedImpossible {
                #expect(refused == 0, "\(level.id): every action accepted")
                #expect(play.outcome == .failedCommit(contrast.reason), "\(level.id): failed commit")
                failed += 1
            } else {
                #expect(play.outcome != .solved, "\(level.id): the contrast never solves")
            }
        }
        #expect(contrasts >= 5)
        #expect(failed >= 5)
    }

    @Test func smallFixtureContrastIsBedZeroModeUp() throws {
        let level: Level = try GF.fxSmall()
        guard let found = try Self.witness(level), let contrast = found.contrast else {
            Issue.record("fx-small has a witness with a contrast")
            return
        }
        #expect(found.target == GF.fxSolution)
        #expect(contrast.move == SF.mode(0, 1), "bed0.mode +1, the first move of the list")
        #expect(contrast.reason == GardenJudgement.seedOutsideSocket(seed: 0, height: 18))
        var actions: [Action] = Replay.actions(for: found)
        actions.removeLast()
        actions.append(.step(control: "bed0.mode", direction: 1, tick: 5))
        actions.append(.commit(tick: 6))
        var play: Play = Play(level: level)
        for action in actions { _ = play.apply(action) }
        #expect(play.outcome == .failedCommit(.seedOutsideSocket(seed: 0, height: 18)))
        #expect(play.moves == 5)
    }

    @Test func stillLevelReportsNoContrast() throws {
        let level: Level = try GF.still()
        let result: GardenSolverResult = try Solver.solve(level)
        guard case .trivial(let found) = result else {
            Issue.record("swg-still solves at its start, got \(result)")
            return
        }
        #expect(found.moves.isEmpty)
        #expect(found.moveCount == 0)
        #expect(found.target == level.startSetting)
        #expect(found.contrast == nil, "no contrast")
        #expect(Puzzle(level: level).moves(in: level.startSetting).isEmpty, "no adjustable dial")
        #expect(Replay.verify(level, witness: found), "a commit at the start solves")
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: found) == commitOnly)
    }

    @Test func noContrastIsAWallStepPastAnEnd() throws {
        var ends: Int = 0
        for level in try Self.smallLevels() {
            guard let found = try Self.witness(level) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            if let contrast = found.contrast {
                #expect(puzzle.apply(contrast.move, to: found.target) != nil, "\(level.id): the contrast applies")
            }
            for index in 0..<level.walls.count where level.walls[index].isAdjustable {
                let allowed: [Int] = level.walls[index].allowedPositions
                var past: [Move] = []
                if found.target.walls[index] == allowed[allowed.count - 1] { past.append(SF.wall(index, 1)) }
                if found.target.walls[index] == allowed[0] { past.append(SF.wall(index, -1)) }
                for move in past {
                    #expect(puzzle.apply(move, to: found.target) == nil, "\(level.id): \(move) is a wall stop")
                    #expect(found.contrast?.move != move, "\(level.id): \(move) is never the contrast")
                    ends += 1
                }
            }
        }
        // swg-narrow's target holds both walls at an end (3 of 2, 3 and 6 of 5, 6), cx-one-mode-tuned's its wall
        // (8 of 4 … 8).
        #expect(ends >= 3)
        let narrow: Level = try GF.narrow()
        guard let found = try Self.witness(narrow) else {
            Issue.record("swg-narrow is solvable")
            return
        }
        // The play refuses the same step after the witness steps as a wall stop.
        var play: Play = Play(level: narrow)
        var actions: [Action] = Replay.actions(for: found)
        actions.removeLast()
        actions.append(.step(control: "wall0.position", direction: 1, tick: actions.count + 1))
        var reasons: [Reason] = []
        for action in actions {
            if case .failure(let rejection) = play.apply(action) { reasons.append(rejection.reason) }
        }
        let expectedReasons: [Reason] = [.wallStop]
        #expect(reasons == expectedReasons)
    }

    // MARK: - Witness checks (T-R03G1002-007, FR-R03G1002-009)

    @Test func everyWitnessWithinBudgetVerifies() throws {
        var verified: Int = 0
        var levels: [Level] = try Self.smallLevels()
        levels.append(try Self.tight())
        levels.append(try Self.marked())
        for level in levels {
            guard let found = try Self.witness(level) else { continue }
            let expected: Bool = found.moveCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            let reached: GardenSetting? = PuzzleReplay.replayed(Puzzle(level: level), moves: found.moves,
                                                                from: level.startSetting)
            #expect(reached == found.target, "\(level.id): the moves reach the target")
            #expect(Puzzle(level: level).isBoard(found.target), "\(level.id): the target is a board")
        }
        // fx-small, cx-one-mode-tuned, swg-still, swg-trough, swg-narrow, swg-three and swg-rest at least.
        #expect(verified >= 7)
    }

    @Test func tamperedWitnessesDoNotVerify() throws {
        var tampered: Int = 0
        for level in try Self.smallLevels() {
            guard let found = try Self.witness(level), !found.moves.isEmpty,
                  Replay.verify(level, witness: found) else { continue }
            var dropped: [Move] = found.moves
            dropped.removeLast()
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: found.target, moves: dropped)),
                    "\(level.id): one move dropped")
            var first: Int = -1
            for index in 0..<level.walls.count where level.walls[index].isAdjustable && first < 0 {
                first = index
            }
            if first < 0 { continue }
            let allowed: [Int] = level.walls[first].allowedPositions
            guard let at = allowed.firstIndex(of: found.target.walls[first]) else {
                Issue.record("\(level.id): the target wall is in its list")
                continue
            }
            let shifted: Int = at + 1 < allowed.count ? at + 1 : at - 1
            var target: GardenSetting = found.target
            target.walls[first] = allowed[shifted]
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: target, moves: found.moves)),
                    "\(level.id): target off by one wall position")
            tampered += 1
        }
        #expect(tampered >= 5)
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() throws {
        // fx-small needs 4 moves; with a budget of 3 the play refuses the fourth.
        let tight: Level = try Self.tight()
        guard let found = try Self.witness(tight) else {
            Issue.record("swg-r-tight is solvable")
            return
        }
        #expect(found.moveCount == 4)
        #expect(found.moveCount > tight.budget)
        #expect(!Replay.verify(tight, witness: found))
        let reached: GardenSetting? = PuzzleReplay.replayed(Puzzle(level: tight), moves: found.moves,
                                                            from: tight.startSetting)
        #expect(reached == found.target, "the puzzle check still holds")
        var play: Play = Play(level: tight)
        var reasons: [Reason] = []
        for action in Replay.actions(for: found) {
            if case .failure(let rejection) = play.apply(action) { reasons.append(rejection.reason) }
        }
        let expectedReasons: [Reason] = [.budgetExhausted]
        #expect(reasons == expectedReasons)
        #expect(play.outcome != .solved)
        let roomy: Level = try Self.tight(budget: 4)
        #expect(Replay.verify(roomy, witness: found))
    }

    @Test func impossibleMarkedLevelDoesNotVerify() throws {
        let small: Level = try GF.fxSmall()
        guard let found = try Self.witness(small) else {
            Issue.record("fx-small is solvable")
            return
        }
        #expect(Replay.verify(small, witness: found))
        let marked: Level = try Self.marked()
        #expect(!Replay.verify(marked, witness: found))
        var play: Play = Play(level: marked)
        for action in Replay.actions(for: found) { _ = play.apply(action) }
        #expect(play.outcome == .impossible)
        guard let markedWitness = try Self.witness(marked) else {
            Issue.record("the marked level is physically solvable")
            return
        }
        #expect(markedWitness.contradictsFlag)
        #expect(!Replay.verify(marked, witness: markedWitness))
    }

    @Test func actionListIsAsStated() throws {
        let level: Level = try GF.fxSmall()
        let short: GardenWitness = Self.handWitness(target: GF.fxSolution, moves: Self.smallMoves())
        let expected: [Action] = [
            .step(control: "bed0.mode", direction: -1, tick: 1),
            .step(control: "wall0.position", direction: 1, tick: 2),
            .step(control: "wall1.position", direction: 1, tick: 3),
            .step(control: "bed2.mode", direction: 1, tick: 4), .commit(tick: 5),
        ]
        #expect(Replay.actions(for: short) == expected)
        #expect(Replay.verify(level, witness: short))
        if let found = try Self.witness(level) {
            #expect(Replay.actions(for: found) == expected, "the solver's witness (acceptance scenario 1)")
        } else {
            Issue.record("fx-small is solvable")
        }
        // Five moves (bed0 1 → 2 → 3 the long way round) where four suffice: refused by the count, though the play
        // solves.
        let around: [Move] = [SF.mode(0, 1), SF.mode(0, 1), SF.wall(0, 1), SF.wall(1, 1), SF.mode(2, 1)]
        let long: GardenWitness = Self.handWitness(target: GF.fxSolution, moves: around)
        #expect(long.moveCount == 5)
        #expect(!Replay.verify(level, witness: long))
        var play: Play = Play(level: level)
        for action in Replay.actions(for: long) { _ = play.apply(action) }
        #expect(play.outcome == .solved)
        // No moves: only a commit, of a start that does not solve.
        let none: GardenWitness = Self.handWitness(target: level.startSetting, moves: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: none) == commitOnly)
        #expect(!Replay.verify(level, witness: none))
        // A target that is not a board (wall 0 at 11) or has the wrong count of walls never verifies.
        let offBoard: GardenWitness = Self.handWitness(target: GardenSetting(walls: [11, 17], modes: [3, 1, 2]),
                                                       moves: Self.smallMoves())
        #expect(!Replay.verify(level, witness: offBoard))
        let shortTarget: GardenWitness = Self.handWitness(target: GardenSetting(walls: [9], modes: [3, 1, 2]),
                                                          moves: Self.smallMoves())
        #expect(!Replay.verify(level, witness: shortTarget))
    }

    // MARK: - Replay digest (T-R03G1002-009, FR-R03G1002-010)

    /// The fixed 20 actions on r03-g10-fx-small (walls 8 of 6 … 10 and 16 of 14 … 18, modes 1, 1, 1 of 1, 2, 3;
    /// budget 6; only walls 9, 17 with modes 3, 1, 2 solves). Comments give (walls; modes) and the moves spent; 6 are
    /// refused.
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.step(control: "bed0.mode", direction: -1, tick: 1))      // 0: (8, 16; 3, 1, 1); 1 move
        s.append(.step(control: "bed3.mode", direction: 1, tick: 2))       // 1: refused: unknownControl
        s.append(.step(control: "wall0.position", direction: 1, tick: 2)) // 2: (9, 16; 3, 1, 1); 2
        s.append(.commit(tick: 3))                                         // 3: failedCommit
        s.append(.step(control: "wall1.position", direction: 1, tick: 3)) // 4: refused: staleTick
        s.append(.step(control: "wall1.position", direction: 1, tick: 4)) // 5: (9, 17; 3, 1, 1); 3, open
        s.append(.step(control: "wall1.position", direction: 1, tick: 5)) // 6: (9, 18; 3, 1, 1); 4
        s.append(.step(control: "wall1.position", direction: 1, tick: 6)) // 7: refused: wallStop
        s.append(.undo(tick: 7))                                           // 8: (9, 17; 3, 1, 1); 3
        s.append(.redo(tick: 8))                                           // 9: (9, 18; 3, 1, 1); 4
        s.append(.undo(tick: 9))                                           // 10: (9, 17; 3, 1, 1); 3
        s.append(.restart(tick: 10))                                       // 11: the start, 0 moves
        s.append(.undo(tick: 11))                                          // 12: (9, 17; 3, 1, 1); 3
        s.append(.redo(tick: 12))                                          // 13: the start, 0
        s.append(.undo(tick: 13))                                          // 14: (9, 17; 3, 1, 1); 3
        s.append(.step(control: "bed2.mode", direction: 1, tick: 14))      // 15: (9, 17; 3, 1, 2); 4
        s.append(.commit(tick: 15))                                        // 16: solved
        s.append(.step(control: "bed0.mode", direction: 1, tick: 16))      // 17: refused: levelEnded
        s.append(.undo(tick: 17))                                          // 18: refused: levelEnded
        s.append(.commit(tick: 18))                                        // 19: refused: levelEnded
        return s
    }

    /// The fingerprints of a fresh play of `level`, then after each action, collected here.
    static func fingerprints(_ level: Level, actions: [Action]) -> [String] {
        var play: Play = Play(level: level)
        var lines: [String] = [play.fingerprint]
        for action in actions {
            _ = play.apply(action)
            lines.append(play.fingerprint)
        }
        return lines
    }

    @Test func scriptMixesStepsRefusalsUndoRedoRestartAndCommits() throws {
        let level: Level = try GF.fxSmall()
        let actions: [Action] = Self.script()
        #expect(actions.count == 20)
        var play: Play = Play(level: level)
        var refused: [Int] = []
        var reasons: [Reason] = []
        let partial: GardenSetting = GardenSetting(walls: [9, 17], modes: [3, 1, 1])
        for index in 0..<actions.count {
            if case .failure(let rejection) = play.apply(actions[index]) {
                refused.append(index)
                reasons.append(rejection.reason)
            }
            if index == 3 {
                let committed: GardenSetting = GardenSetting(walls: [9, 16], modes: [3, 1, 1])
                #expect(play.setting == committed)
                #expect(play.moves == 2)
                let judged: GardenJudgement = Field.physicalJudge(level, committed)
                #expect(judged != .solved)
                #expect(play.outcome == .failedCommit(judged), "the first commit fails")
            }
            if index == 7 {
                #expect(play.setting == GardenSetting(walls: [9, 18], modes: [3, 1, 1]), "wall 1 at its end")
                #expect(play.moves == 4)
            }
            if index == 10 {
                #expect(play.setting == partial)
                #expect(play.moves == 3)
            }
            if index == 13 {
                #expect(play.setting == level.startSetting, "redo of the restart")
                #expect(play.moves == 0)
            }
            if index == 16 {
                #expect(play.outcome == .solved, "the second commit solves")
            }
        }
        let expectedRefused: [Int] = [1, 4, 7, 17, 18, 19]
        #expect(refused == expectedRefused)
        let expectedReasons: [Reason] = [.unknownControl, .staleTick, .wallStop, .levelEnded, .levelEnded,
                                         .levelEnded]
        #expect(reasons == expectedReasons)
        #expect(play.setting == GF.fxSolution)
        #expect(play.moves == 4)
        #expect(play.outcome == .solved)
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try GF.fxSmall()
        let hash: String = Replay.digest(level, actions: Self.script())
        #expect(hash.count == 64)
        if Self.pinnedDigest.isEmpty {
            print("StandingWaveGardenReplayTests pin digest: \(hash)")
            Issue.record("RECORD: pin StandingWaveGardenReplayTests.pinnedDigest = \(hash)")
        } else {
            #expect(hash == Self.pinnedDigest, "pinned replay digest")
        }
    }

    @Test func digestEqualsTheChainOfCollectedFingerprints() throws {
        let level: Level = try GF.fxSmall()
        let actions: [Action] = Self.script()
        let value: String = Replay.digest(level, actions: actions)
        let lines: [String] = Self.fingerprints(level, actions: actions)
        #expect(lines.count == 21)
        #expect(value == FingerprintChain.digest(lines))
        var chain: FingerprintChain = FingerprintChain()
        var text: String = ""
        for line in lines {
            #expect(line.count == 64)
            chain.append(line)
            text += line + "\n"
        }
        #expect(value == chain.digest)
        #expect(value == StableHash.sha256Hex(Array(text.utf8)))
        // A refused action repeats the line before it (the fingerprint excludes the last tick).
        #expect(lines[2] == lines[1], "refused unknown control")
        #expect(lines[4] != lines[3], "the failed commit changes the outcome")
        #expect(lines[5] == lines[4], "refused stale tick")
        #expect(lines[8] == lines[7], "refused wall stop")
        #expect(lines[9] == lines[6], "undo back to three moves at (9, 17; 3, 1, 1)")
        #expect(lines[10] == lines[7], "redo to four moves at (9, 18; 3, 1, 1)")
        #expect(lines[11] == lines[6], "undo again")
        #expect(lines[12] == lines[0], "restart is the start")
        #expect(lines[13] == lines[6], "undo of the restart")
        #expect(lines[14] == lines[0], "redo of the restart")
        #expect(lines[15] == lines[6], "undo after a restart and after a redo of it reach the same state")
        #expect(lines[17] != lines[16], "the solving commit changes the outcome")
        #expect(lines[20] == lines[17], "nothing changes after the level ends")
        let empty: String = Replay.digest(level, actions: [])
        let emptyExpected: String = StableHash.sha256Hex(Array((Play(level: level).fingerprint + "\n").utf8))
        #expect(empty == emptyExpected)
    }

    @Test func digestChangesWithOneAction() throws {
        let level: Level = try GF.fxSmall()
        let actions: [Action] = Self.script()
        let first: String = Replay.digest(level, actions: actions)
        let again: String = Replay.digest(level, actions: actions)
        #expect(again == first)
        var changed: [Action] = actions
        changed[0] = .step(control: "bed0.mode", direction: 1, tick: 1)
        let changedDigest: String = Replay.digest(level, actions: changed)
        #expect(changedDigest != first)
        var late: [Action] = actions
        late[15] = .step(control: "bed2.mode", direction: -1, tick: 14)
        let lateDigest: String = Replay.digest(level, actions: late)
        #expect(lateDigest != first)
    }

    // MARK: - Shared pipeline (T-R03G1002-009, FR-R03G1002-012, SC-R03G1002-007)

    @Test func certifyAgreesWithWitnesses() throws {
        var certified: Int = 0
        var uniqueLevels: Int = 0
        for level in try Self.smallLevels() {
            guard !level.certifiedImpossible, let found = try Self.witness(level), found.isUnique,
                  found.moveCount >= 1 else { continue }
            uniqueLevels += 1
            let rules: Puzzle = Puzzle(level: level)
            let branching: Int = max(1, rules.moves(in: level.startSetting).count)
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: found.moveCount,
                                                            maxBranching: branching, nodeBudget: 1_000_000)
            let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                rulesID: rules.rulesID, start: level.startSetting, solution: found.moves, budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(stored, rules: rules)
            #expect(certificate.verdict == .valid, "\(level.id): verdict")
            #expect(certificate.shortest == found.moveCount, "\(level.id): shortest")
            if certificate.verdict == .valid && certificate.shortest == found.moveCount { certified += 1 }
        }
        #expect(certified == uniqueLevels, "every small unique level")
        #expect(certified >= 5)
    }

    @Test func pipelinePartsCarryMovesCountAndWork() throws {
        var checked: Int = 0
        for level in try Self.smallLevels() {
            guard let found = try Self.witness(level) else { continue }
            let parts: (solution: [Move], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.moves, "\(level.id): solution")
            #expect(parts.shortest == found.moveCount, "\(level.id): shortest")
            #expect(parts.shortest == found.moves.count, "\(level.id): shortest is the move count")
            #expect(parts.explored == found.work, "\(level.id): explored")
            checked += 1
        }
        #expect(checked >= 7)
    }
}
