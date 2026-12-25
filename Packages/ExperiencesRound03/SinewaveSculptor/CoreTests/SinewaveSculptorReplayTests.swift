// SinewaveSculptorReplayTests — feature R03-G11-02 T-R03G1102-008 and T-R03G1102-010 (agent C) (User Stories 3, 4
// and 5; FR-R03G1102-009, 010, 012; SC-R03G1102-004, 005, 007; research S6 … S9;
// contracts/sinewave-sculptor-solver.md). The public checks of Sinewave Sculptor's solver output, the replay digest
// and the shared pipeline:
// - Certificates: every certificate of the small levels (the R03-G11-01 fixtures of at most 4,096 settings, so
//   r03-g11-cx-order and r03-g11-cx-extra-windows included, then `SculptorSolverFixtures.small()` and the three new
//   counterexamples, r03-g11-cx-blocked among them) is accepted by `verifyCertificate`, which returns the count of the
//   solver suite's brute force (`SculptorSolverFixtures.brute`, `physicalJudge` only, never the solver). fx-small is
//   unique (1), ss-negative has 4 solutions, ss-quad 3, cx-order-own 17, the counterexamples cx-order,
//   cx-extra-windows and cx-blocked 0. Refused: wrong domain sizes (size), a dead end that some completion solves
//   (notViolated, at the root and in place of every listed solution under every constraint number), a removed entry
//   (gap), a repeated entry (overlap), and listed solutions that do not solve (notSolved).
// - Contrast: every reported contrast is listed by `moves(in:)`, accepted by `apply`, does not solve, and its reason
//   equals `physicalJudge` of its setting; where witness moves + 1 ≤ budget and the level is not
//   `certifiedImpossible`, the witness actions, the contrast as one action and a commit give exactly
//   `failedCommit(reason)`. On fx-small the contrast is harmonic1.amplitude +1 with missedWindow(window: 0); on
//   ss-five it is harmonic0.amplitude −1 (+1 is an amplitude stop at 8); ss-still (no adjustable dial) reports none;
//   no contrast is an amplitude step past an end.
// - Witness checks: `verify` is true for every witness within budget; false for a dropped move, a target off by one
//   phase step, a witness needing more moves than the budget (fx-small with budget 3) and a `certifiedImpossible`
//   level; false for six moves where four suffice, though the play solves. `actions(for:)` gives the stated list.
// - Replay digest: the plan's 20-action list on r03-g11-fx-small (an amplitude stop, a fixed dial, an unknown
//   control, a stale tick, steps, undo, redo, a failed commit, restart, a solving commit and three actions after the
//   end) has a pinned digest (RECORD rule) and each action's accept or refusal kind equals the plan's table; the
//   digest equals `FingerprintChain.digest` of the fingerprints collected here; one changed action changes it.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness moves (minLength 1, maxLength = move
//   count, nodeBudget 1,000,000) gives `valid` with shortest equal to the move count on every small unique level, at
//   least 5; `pipelineParts` gives (moves, moveCount, work).
//
// Pinning rule (tasks.md): while `pinnedDigest` is "RECORD" the digest test prints the computed digest and records an
// issue (`SculptorFixtures.checkPin`); the lead pins the value after two agreeing host runs.
//
// Levels defined here: fx-small with budget 3 (ss-r-tight; its witness needs 4 moves) and fx-small marked
// `certifiedImpossible` (ss-r-marked), both through `SinewaveSculptorLevelTests.base(...)`. The brute force and the
// move builders are the solver suite's (`SculptorSolverFixtures`); none is written here. Every name of that enum used
// here is marked `ASSUMES` at its first use (agent D's file is written in parallel).
// Explicit types, plain loops; no mutating call inside an expectation.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SinewaveSculptorCore

@Suite struct SinewaveSculptorReplayTests {
    typealias Level = SinewaveSculptorLevel
    typealias Loop = SinewaveSculptorLoop
    typealias Puzzle = SinewaveSculptorPuzzle
    typealias Move = SinewaveSculptorPuzzle.Move
    typealias Play = SinewaveSculptorPlay
    typealias Action = SinewaveSculptorAction
    typealias Reason = ActionRejected.Reason
    typealias Replay = SinewaveSculptorReplay
    typealias Solver = SinewaveSculptorSolver
    typealias F = SculptorFixtures
    typealias LT = SinewaveSculptorLevelTests
    typealias SF = SculptorSolverFixtures

    /// The pinned digest of ``script()`` on r03-g11-fx-small. "RECORD" until the lead pins the value printed by two
    /// agreeing host runs (T-R03G1102-010); the simulators must reproduce it.
    static let pinnedDigest: String = "26d25e6e7fdbf9b623ca067aadf56a9222867622a584522cc474ab47b2cd8403"

    /// The most settings a small level may have here.
    static let settingLimit: Int = 4_096

    // MARK: - Levels

    /// fx-small with budget 3: its witness needs 4 moves, so the play refuses the fourth step.
    static func tight(budget: Int = 3) throws -> Level {
        try LT.base(id: "ss-r-tight", budget: budget)
    }

    /// fx-small marked `certifiedImpossible`: physically solvable, but every commit ends `impossible`.
    static func marked() throws -> Level {
        try LT.base(id: "ss-r-marked", certifiedImpossible: true)
    }

    /// The small levels: the R03-G11-01 fixtures of at most ``settingLimit`` settings (all but ss-six), then the
    /// solver suite's small levels and its three new counterexamples whose ids are not already listed.
    static func smallLevels() throws -> [Level] {
        var result: [Level] = []
        var seen: Set<String> = []
        let fixtures: [Level] = try F.fixtures()
        for index in 0..<fixtures.count where F.settingCounts[index] <= Self.settingLimit {
            result.append(fixtures[index])
            seen.insert(fixtures[index].id)
        }
        // ASSUMES: SculptorSolverFixtures.small() (throwing or not) returns [SinewaveSculptorLevel], the sf-* levels
        // and the small R03-G11-01 fixtures; cxNowrap(), cxEdgeCut() and cxBlocked() each return one level.
        var more: [Level] = try SF.small()
        more.append(try SF.cxNowrap())
        more.append(try SF.cxEdgeCut())
        more.append(try SF.cxBlocked())
        for level in more where !seen.contains(level.id) {
            result.append(level)
            seen.insert(level.id)
        }
        return result
    }

    // MARK: - Helpers

    /// The number of solving settings of `level` by the solver suite's one brute force.
    static func bruteCount(_ level: Level) -> Int {
        // ASSUMES: SculptorSolverFixtures.brute(_:start:) takes (SinewaveSculptorLevel, start: LoopSetting), does not
        // throw, and returns a value with an Int field `count` (the number of solving settings).
        SF.brute(level, start: level.startSetting).count
    }

    /// The domain size of every variable, written out here.
    static func sizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        for dial in Loop.variables(level) { result.append(Loop.domain(level, dial).count) }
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
    static func outcome(_ level: Level) throws -> (witness: SculptorWitness?, certificate: ProductRefutation?) {
        let result: SculptorSolverResult = try Solver.solve(level)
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
    static func witness(_ level: Level) throws -> SculptorWitness? {
        try outcome(level).witness
    }

    /// The solver's certificate of `level`, or nil.
    static func certificate(_ level: Level) throws -> ProductRefutation? {
        try outcome(level).certificate
    }

    /// `witness` with its target and moves replaced, every other field kept.
    static func rebuilt(_ witness: SculptorWitness, target: LoopSetting, moves: [Move]) -> SculptorWitness {
        SculptorWitness(target: target, moves: moves, changedVariables: witness.changedVariables,
                        solutionCount: witness.solutionCount, work: witness.work, contrast: witness.contrast,
                        certificate: witness.certificate, contradictsFlag: witness.contradictsFlag)
    }

    /// A hand-made witness of `moves` to `target` (no contrast, no certificate).
    static func handWitness(target: LoopSetting, moves: [Move]) -> SculptorWitness {
        SculptorWitness(target: target, moves: moves, changedVariables: 0, solutionCount: 1, work: 1, contrast: nil,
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

    /// The fx-small witness of the acceptance scenario: harmonic1.amplitude +1, harmonic2.amplitude +1,
    /// harmonic2.phase −1 twice (phases 0 → 20 → 16 on the ring 0, 4, … 20).
    static func smallMoves() -> [Move] {
        // ASSUMES: SculptorSolverFixtures.amp(_ harmonic: Int, _ direction: Int) -> Move and
        // SculptorSolverFixtures.phase(_ harmonic: Int, _ direction: Int) -> Move (non-throwing).
        [SF.amp(1, 1), SF.amp(2, 1), SF.phase(2, -1), SF.phase(2, -1)]
    }

    // MARK: - Certificates (T-R03G1102-008, SC-R03G1102-004)

    @Test func certificatesProveTheBruteForceCount() throws {
        var checked: Int = 0
        var unique: Int = 0
        var multiple: Int = 0
        var none: Int = 0
        for level in try Self.smallLevels() {
            let expected: Int = Self.bruteCount(level)
            let found: (witness: SculptorWitness?, certificate: ProductRefutation?) = try Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == expected, "\(level.id): proven count")
            #expect(certificate.solutions.count == expected, "\(level.id): listed solutions")
            #expect(certificate.domainSizes == Self.sizes(level), "\(level.id): domain sizes")
            #expect(Replay.domainSizes(level) == Self.sizes(level), "\(level.id): replay domain sizes")
            if let witness = found.witness {
                #expect(witness.solutionCount == expected, "\(level.id): solution count")
                #expect(witness.isUnique == (expected == 1), "\(level.id): uniqueness")
            } else {
                #expect(expected == 0, "\(level.id): no witness only when nothing solves")
            }
            if proven == 0 { none += 1 }
            if proven == 1 { unique += 1 }
            if proven >= 2 { multiple += 1 }
            checked += 1
        }
        // Nine R03-G11-01 fixtures of at most 4,096 settings, the sf-* levels and the three new counterexamples.
        #expect(checked >= 20)
        #expect(unique >= 5)
        #expect(multiple >= 3)
        #expect(none >= 3)
    }

    @Test func uniqueMultiAndImpossibleLevelsAreProven() throws {
        let cases: [(Level, Int)] = [
            (try F.fxSmall(), 1), (try F.still(), 1), (try F.five(), 1), (try F.negative(), 4), (try F.quad(), 3),
            (try F.cxOrderOwn(), 17), (try F.cxOrder(), 0), (try F.cxExtraWindows(), 0), (try SF.cxBlocked(), 0),
        ]
        for (level, count) in cases {
            #expect(Self.bruteCount(level) == count, "\(level.id): brute force")
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == count, "\(level.id)")
        }
        // fx-small: variables (harmonic1.amplitude of 0 … 3, harmonic1.phase of 0, 3, … 21, harmonic2.amplitude of
        // 0 … 2, harmonic2.phase of 0, 4, … 20); the solution amplitudes 1, 1 and phases 0, 16 are indices 1, 0, 1, 4.
        let small: ProductRefutation? = try Self.certificate(try F.fxSmall())
        let smallExpected: [[Int]] = [[1, 0, 1, 4]]
        #expect(small?.solutions == smallExpected)
        let smallSizes: [Int] = [4, 8, 3, 6]
        #expect(Self.sizes(try F.fxSmall()) == smallSizes)
        // The three counterexamples are unsolvable, never a witness; only cx-order carries the flag.
        for level in [try F.cxOrder(), try F.cxExtraWindows(), try SF.cxBlocked()] {
            let result: SculptorSolverResult = try Solver.solve(level)
            if case .unsolvable = result {} else { Issue.record("\(level.id) must be unsolvable, got \(result)") }
        }
        let flagged: Level = try F.cxOrder()
        #expect(flagged.certifiedImpossible, "cx-order carries the flag")
    }

    @Test func wrongDomainSizesAreRefused() throws {
        let small: Level = try F.fxSmall()
        guard let certificate = try Self.certificate(small), let other = try Self.certificate(try F.cxOrder())
        else {
            Issue.record("no certificate")
            return
        }
        // Another level's certificate (cx-order: sizes 3, 8).
        let error: RefutationError? = Self.refusal(small, other)
        if case .size = error {} else { Issue.record("expected a size refusal, got \(String(describing: error))") }
        #expect(error?.reasonCode == "vc.refutation.size")
        // One variable more, and harmonic2's phase ring one shorter.
        let extra: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes + [1],
                                                         entries: certificate.entries)
        if case .size = Self.refusal(small, extra) {} else { Issue.record("expected a size refusal (extra)") }
        var shorter: [Int] = certificate.domainSizes
        shorter[shorter.count - 1] -= 1
        let short: ProductRefutation = ProductRefutation(domainSizes: shorter, entries: certificate.entries)
        if case .size = Self.refusal(small, short) {} else { Issue.record("expected a size refusal (short)") }
    }

    @Test func deadEndThatSomeCompletionSolvesIsRefused() throws {
        // The root of fx-small: no dial decided, and the completion (amplitudes 1, 1; phases 0, 16) solves, so no
        // constraint is violated there (the reach boxes are sound).
        let small: Level = try F.fxSmall()
        let sizes: [Int] = Self.sizes(small)
        for constraint in -1...Loop.constraintCount(small) {
            let root: ProductRefutation = ProductRefutation(domainSizes: sizes, entries: [.deadEnd(
                prefix: [], constraint: constraint)])
            let error: RefutationError? = Self.refusal(small, root)
            #expect(error == RefutationError.notViolated(entry: 0), "root, constraint \(constraint)")
            #expect(error?.reasonCode == "vc.refutation.notViolated")
        }
    }

    @Test func deadEndHidingASolutionIsRefused() throws {
        var tampered: Int = 0
        for level in [try F.fxSmall(), try F.negative(), try F.cxOrderOwn()] {
            guard let certificate = try Self.certificate(level), let listed = Self.firstSolution(certificate) else {
                Issue.record("\(level.id): no certificate with a listed solution")
                continue
            }
            for constraint in -1...Loop.constraintCount(level) {
                var entries: [RefutationEntry] = certificate.entries
                entries[listed.index] = .deadEnd(prefix: listed.setting, constraint: constraint)
                let changed: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes,
                                                                   entries: entries)
                #expect(Self.refusal(level, changed) == RefutationError.notViolated(entry: listed.index),
                        "\(level.id): constraint \(constraint)")
                tampered += 1
            }
        }
        // fx-small and ss-negative have one void (constraints −1 … 2), cx-order-own none (−1 … 1).
        #expect(tampered >= 11)
    }

    @Test func gapIsRefused() throws {
        var checked: Int = 0
        for level in [try F.fxSmall(), try SF.cxBlocked(), try F.quad()] {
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
        for level in [try F.fxSmall(), try SF.cxBlocked(), try F.quad()] {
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
        for level in [try F.fxSmall(), try F.cxOrder(), try SF.cxBlocked()] {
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

    // MARK: - Contrast (T-R03G1102-008, SC-R03G1102-005)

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
                    #expect(Loop.physicalJudge(level, next) == .solved, "\(level.id): \(move) still solves")
                }
                continue
            }
            let listed: [Move] = puzzle.moves(in: found.target)
            #expect(listed.contains(contrast.move), "\(level.id): the contrast is a listed move")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is accepted by apply")
                continue
            }
            let judged: LoopJudgement = Loop.physicalJudge(level, moved)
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

    @Test func smallFixtureContrastIsHarmonicOneAmplitudeUp() throws {
        let level: Level = try F.fxSmall()
        guard let found = try Self.witness(level), let contrast = found.contrast else {
            Issue.record("fx-small has a witness with a contrast")
            return
        }
        #expect(found.target == F.fxSolution)
        #expect(contrast.move == SF.amp(1, 1), "harmonic1.amplitude +1, the first move of the list")
        #expect(contrast.reason == LoopJudgement.missedWindow(window: 0))
        var actions: [Action] = Replay.actions(for: found)
        actions.removeLast()
        actions.append(.step(control: "harmonic1.amplitude", direction: 1, tick: 5))
        actions.append(.commit(tick: 6))
        var play: Play = Play(level: level)
        for action in actions { _ = play.apply(action) }
        #expect(play.outcome == .failedCommit(.missedWindow(window: 0)))
        #expect(play.moves == 5)
    }

    @Test func fiveContrastIsHarmonicZeroAmplitudeDown() throws {
        let level: Level = try F.five()
        guard let found = try Self.witness(level), let contrast = found.contrast else {
            Issue.record("ss-five has a witness with a contrast")
            return
        }
        // harmonic0.amplitude +1 is listed first but is an amplitude stop at 8, so it is skipped.
        #expect(found.target.amplitudes[0] == 8, "harmonic0 at the end of 6, 7, 8")
        #expect(Puzzle(level: level).apply(SF.amp(0, 1), to: found.target) == nil, "+1 is an amplitude stop")
        #expect(contrast.move == SF.amp(0, -1), "harmonic0.amplitude −1")
        guard let moved = Puzzle(level: level).apply(contrast.move, to: found.target) else {
            Issue.record("the contrast applies")
            return
        }
        let judged: LoopJudgement = Loop.physicalJudge(level, moved)
        #expect(judged != .solved)
        #expect(judged == contrast.reason)
    }

    @Test func stillLevelReportsNoContrast() throws {
        let level: Level = try F.still()
        let result: SculptorSolverResult = try Solver.solve(level)
        guard case .trivial(let found) = result else {
            Issue.record("ss-still solves at its start, got \(result)")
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

    @Test func noContrastIsAnAmplitudeStepPastAnEnd() throws {
        var ends: Int = 0
        for level in try Self.smallLevels() {
            guard let found = try Self.witness(level) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            if let contrast = found.contrast {
                #expect(puzzle.apply(contrast.move, to: found.target) != nil, "\(level.id): the contrast applies")
            }
            for index in 0..<level.harmonics.count where level.harmonics[index].isAmplitudeAdjustable {
                let allowed: [Int] = level.harmonics[index].allowedAmplitudes
                var past: [Move] = []
                if found.target.amplitudes[index] == allowed[allowed.count - 1] { past.append(SF.amp(index, 1)) }
                if found.target.amplitudes[index] == allowed[0] { past.append(SF.amp(index, -1)) }
                for move in past {
                    #expect(puzzle.apply(move, to: found.target) == nil, "\(level.id): \(move) is an amplitude stop")
                    #expect(found.contrast?.move != move, "\(level.id): \(move) is never the contrast")
                    ends += 1
                }
            }
        }
        // ss-five's target holds harmonic0 at 8, the end of 6, 7, 8.
        #expect(ends >= 1)
        let five: Level = try F.five()
        guard let found = try Self.witness(five) else {
            Issue.record("ss-five is solvable")
            return
        }
        // The play refuses the same step after the witness steps as an amplitude stop.
        var play: Play = Play(level: five)
        var actions: [Action] = Replay.actions(for: found)
        actions.removeLast()
        actions.append(.step(control: "harmonic0.amplitude", direction: 1, tick: actions.count + 1))
        var reasons: [Reason] = []
        for action in actions {
            if case .failure(let rejection) = play.apply(action) { reasons.append(rejection.reason) }
        }
        let expectedReasons: [Reason] = [.amplitudeStop]
        #expect(reasons == expectedReasons)
    }

    // MARK: - Witness checks (T-R03G1102-008, FR-R03G1102-009)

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
            let reached: LoopSetting? = PuzzleReplay.replayed(Puzzle(level: level), moves: found.moves,
                                                              from: level.startSetting)
            #expect(reached == found.target, "\(level.id): the moves reach the target")
            #expect(Puzzle(level: level).isBoard(found.target), "\(level.id): the target is a board")
        }
        // fx-small, cx-order-own, ss-still, ss-quad, ss-five, ss-negative and the solvable sf-* levels at least.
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
            for index in 0..<level.harmonics.count where level.harmonics[index].isPhaseAdjustable && first < 0 {
                first = index
            }
            if first < 0 { continue }
            let allowed: [Int] = level.harmonics[first].allowedPhases
            guard let at = allowed.firstIndex(of: found.target.phases[first]) else {
                Issue.record("\(level.id): the target phase is in its list")
                continue
            }
            var target: LoopSetting = found.target
            target.phases[first] = allowed[(at + 1) % allowed.count]
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: target, moves: found.moves)),
                    "\(level.id): target off by one phase step")
            tampered += 1
        }
        #expect(tampered >= 5)
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() throws {
        // fx-small needs 4 moves; with a budget of 3 the play refuses the fourth.
        let tight: Level = try Self.tight()
        guard let found = try Self.witness(tight) else {
            Issue.record("ss-r-tight is solvable")
            return
        }
        #expect(found.moveCount == 4)
        #expect(found.moveCount > tight.budget)
        #expect(!Replay.verify(tight, witness: found))
        let reached: LoopSetting? = PuzzleReplay.replayed(Puzzle(level: tight), moves: found.moves,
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
        let small: Level = try F.fxSmall()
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
        let level: Level = try F.fxSmall()
        let short: SculptorWitness = Self.handWitness(target: F.fxSolution, moves: Self.smallMoves())
        let expected: [Action] = [
            .step(control: "harmonic1.amplitude", direction: 1, tick: 1),
            .step(control: "harmonic2.amplitude", direction: 1, tick: 2),
            .step(control: "harmonic2.phase", direction: -1, tick: 3),
            .step(control: "harmonic2.phase", direction: -1, tick: 4), .commit(tick: 5),
        ]
        #expect(Replay.actions(for: short) == expected)
        #expect(Replay.verify(level, witness: short))
        if let found = try Self.witness(level) {
            #expect(Replay.actions(for: found) == expected, "the solver's witness (acceptance scenario)")
        } else {
            Issue.record("fx-small is solvable")
        }
        // Six moves (harmonic2's phase 0 → 4 → 8 → 12 → 16 the long way round) where four suffice: refused by the
        // count, though the play solves within the budget of 6.
        let around: [Move] = [SF.amp(1, 1), SF.amp(2, 1), SF.phase(2, 1), SF.phase(2, 1), SF.phase(2, 1),
                              SF.phase(2, 1)]
        let long: SculptorWitness = Self.handWitness(target: F.fxSolution, moves: around)
        #expect(long.moveCount == 6)
        #expect(!Replay.verify(level, witness: long))
        var play: Play = Play(level: level)
        for action in Replay.actions(for: long) { _ = play.apply(action) }
        #expect(play.outcome == .solved)
        // No moves: only a commit, of a start that does not solve.
        let none: SculptorWitness = Self.handWitness(target: level.startSetting, moves: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: none) == commitOnly)
        #expect(!Replay.verify(level, witness: none))
        // A target that is not a board (harmonic1 at amplitude 4, outside 0 … 3; harmonic0 moved off its fixed 6) or
        // has the wrong count of harmonics never verifies.
        let offList: SculptorWitness = Self.handWitness(
            target: LoopSetting(amplitudes: [6, 4, 1], phases: [0, 0, 16]), moves: Self.smallMoves())
        #expect(!Replay.verify(level, witness: offList))
        let movedFixed: SculptorWitness = Self.handWitness(
            target: LoopSetting(amplitudes: [5, 1, 1], phases: [0, 0, 16]), moves: Self.smallMoves())
        #expect(!Replay.verify(level, witness: movedFixed))
        let shortTarget: SculptorWitness = Self.handWitness(
            target: LoopSetting(amplitudes: [6, 1], phases: [0, 0]), moves: Self.smallMoves())
        #expect(!Replay.verify(level, witness: shortTarget))
    }

    // MARK: - Replay digest (T-R03G1102-010, FR-R03G1102-010)

    /// The plan's 20 actions on r03-g11-fx-small (budget 6; harmonic0 fixed at amplitude 6, phase 0; harmonic1 over
    /// amplitudes 0 … 3 and phases 0, 3, … 21; harmonic2 over amplitudes 0 … 2 and phases 0, 4, … 20; start
    /// amplitudes 6, 0, 0 and phases 0, 0, 0; only amplitudes 6, 1, 1 with phases 0, 0, 16 solves). Comments give
    /// (amplitudes; phases) and the moves spent; 7 are refused.
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.step(control: "harmonic1.amplitude", direction: -1, tick: 1)) // 0: refused: amplitudeStop
        s.append(.step(control: "harmonic0.amplitude", direction: 1, tick: 2))  // 1: refused: fixedDial
        s.append(.step(control: "harmonic9.phase", direction: 1, tick: 3))      // 2: refused: unknownControl
        s.append(.step(control: "harmonic1.amplitude", direction: 1, tick: 4))  // 3: (6, 1, 0; 0, 0, 0); 1 move
        s.append(.step(control: "harmonic1.phase", direction: 1, tick: 4))      // 4: refused: staleTick
        s.append(.step(control: "harmonic1.phase", direction: 1, tick: 5))      // 5: (6, 1, 0; 0, 3, 0); 2
        s.append(.undo(tick: 6))                                                // 6: (6, 1, 0; 0, 0, 0); 1
        s.append(.redo(tick: 7))                                                // 7: (6, 1, 0; 0, 3, 0); 2
        s.append(.commit(tick: 8))                                              // 8: failedCommit, open
        s.append(.restart(tick: 9))                                             // 9: the start, 0 moves
        s.append(.step(control: "harmonic1.amplitude", direction: 1, tick: 10)) // 10: (6, 1, 0; 0, 0, 0); 1
        s.append(.step(control: "harmonic2.amplitude", direction: 1, tick: 11)) // 11: (6, 1, 1; 0, 0, 0); 2
        s.append(.step(control: "harmonic2.phase", direction: -1, tick: 12))    // 12: (6, 1, 1; 0, 0, 20); 3
        s.append(.step(control: "harmonic2.phase", direction: -1, tick: 13))    // 13: (6, 1, 1; 0, 0, 16); 4
        s.append(.undo(tick: 14))                                               // 14: (6, 1, 1; 0, 0, 20); 3
        s.append(.redo(tick: 15))                                               // 15: (6, 1, 1; 0, 0, 16); 4
        s.append(.commit(tick: 16))                                             // 16: solved
        s.append(.step(control: "harmonic1.amplitude", direction: 1, tick: 17)) // 17: refused: levelEnded
        s.append(.undo(tick: 18))                                               // 18: refused: levelEnded
        s.append(.commit(tick: 19))                                             // 19: refused: levelEnded
        return s
    }

    /// The plan's expected kind of each action of ``script()``: `accepted`, `failedCommit`, `solved`, or the
    /// refusal reason's raw value.
    static let expectedKinds: [String] = [
        "amplitudeStop", "fixedDial", "unknownControl", "accepted", "staleTick", "accepted", "accepted", "accepted",
        "failedCommit", "accepted", "accepted", "accepted", "accepted", "accepted", "accepted", "accepted", "solved",
        "levelEnded", "levelEnded", "levelEnded",
    ]

    /// The kind of one `apply` result: the refusal reason's raw value, `failedCommit` or `solved` for those outcomes,
    /// `impossible` for that one, else `accepted`.
    static func kind(_ result: Result<Play.Outcome, ActionRejected>) -> String {
        switch result {
        case .failure(let rejection):
            return rejection.reason.rawValue
        case .success(let outcome):
            switch outcome {
            case .failedCommit: return "failedCommit"
            case .solved: return "solved"
            case .impossible: return "impossible"
            case .open: return "accepted"
            }
        }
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

    @Test func scriptKindsEqualThePlanTable() throws {
        let level: Level = try F.fxSmall()
        let actions: [Action] = Self.script()
        #expect(actions.count == 20)
        #expect(Self.expectedKinds.count == 20)
        var play: Play = Play(level: level)
        var kinds: [String] = []
        let partial: LoopSetting = LoopSetting(amplitudes: [6, 1, 0], phases: [0, 3, 0])
        let oneLeft: LoopSetting = LoopSetting(amplitudes: [6, 1, 1], phases: [0, 0, 20])
        for index in 0..<actions.count {
            let result: Result<Play.Outcome, ActionRejected> = play.apply(actions[index])
            kinds.append(Self.kind(result))
            if index == 5 {
                #expect(play.setting == partial)
                #expect(play.moves == 2, "2 moves after action 6")
            }
            if index == 6 {
                #expect(play.moves == 1, "undo back to 1 move")
            }
            if index == 8 {
                #expect(play.setting == partial)
                #expect(play.moves == 2)
                let judged: LoopJudgement = Loop.physicalJudge(level, partial)
                #expect(judged != .solved)
                #expect(play.outcome == .failedCommit(judged), "the first commit fails, play open")
                #expect(!play.outcome.hasEnded)
            }
            if index == 9 {
                #expect(play.setting == level.startSetting, "restart")
                #expect(play.moves == 0)
            }
            if index == 13 {
                #expect(play.setting == F.fxSolution)
                #expect(play.moves == 4, "4 moves after action 14")
            }
            if index == 14 {
                #expect(play.setting == oneLeft)
                #expect(play.moves == 3)
            }
        }
        #expect(kinds == Self.expectedKinds)
        #expect(play.setting == F.fxSolution)
        #expect(play.moves == 4)
        #expect(play.outcome == .solved)
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try F.fxSmall()
        let hash: String = Replay.digest(level, actions: Self.script())
        #expect(hash.count == 64)
        F.checkPin("replay digest", hash, Self.pinnedDigest)
    }

    @Test func digestEqualsTheChainOfCollectedFingerprints() throws {
        let level: Level = try F.fxSmall()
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
        // lines[i + 1] follows action i. A refused action repeats the line before it (the fingerprint excludes the
        // last tick).
        #expect(lines[1] == lines[0], "refused amplitude stop")
        #expect(lines[2] == lines[0], "refused fixed dial")
        #expect(lines[3] == lines[0], "refused unknown control")
        #expect(lines[4] != lines[0], "an accepted step")
        #expect(lines[5] == lines[4], "refused stale tick")
        #expect(lines[7] == lines[4], "undo back to one move at (6, 1, 0; 0, 0, 0)")
        #expect(lines[8] == lines[6], "redo to two moves at (6, 1, 0; 0, 3, 0)")
        #expect(lines[9] != lines[8], "the failed commit changes the outcome")
        #expect(lines[10] == lines[0], "restart is the start")
        #expect(lines[11] == lines[4], "the same step after a restart reaches the same state")
        #expect(lines[15] == lines[13], "undo to (6, 1, 1; 0, 0, 20)")
        #expect(lines[16] == lines[14], "redo to the solution")
        #expect(lines[17] != lines[16], "the solving commit changes the outcome")
        #expect(lines[18] == lines[17], "refused after the end")
        #expect(lines[20] == lines[17], "nothing changes after the level ends")
        let empty: String = Replay.digest(level, actions: [])
        let emptyExpected: String = StableHash.sha256Hex(Array((Play(level: level).fingerprint + "\n").utf8))
        #expect(empty == emptyExpected)
    }

    @Test func digestChangesWithOneAction() throws {
        let level: Level = try F.fxSmall()
        let actions: [Action] = Self.script()
        let first: String = Replay.digest(level, actions: actions)
        let again: String = Replay.digest(level, actions: actions)
        #expect(again == first)
        var changed: [Action] = actions
        changed[3] = .step(control: "harmonic1.amplitude", direction: -1, tick: 4)
        let changedDigest: String = Replay.digest(level, actions: changed)
        #expect(changedDigest != first)
        var late: [Action] = actions
        late[13] = .step(control: "harmonic2.phase", direction: 1, tick: 13)
        let lateDigest: String = Replay.digest(level, actions: late)
        #expect(lateDigest != first)
    }

    // MARK: - Shared pipeline (T-R03G1102-010, FR-R03G1102-012, SC-R03G1102-007)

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
