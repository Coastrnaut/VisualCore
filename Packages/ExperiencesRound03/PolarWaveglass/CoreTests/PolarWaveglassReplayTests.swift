// PolarWaveglassReplayTests — feature R03-G09-02 T-R03G0902-007 and T-R03G0902-009 (agent B) (User Stories 3, 4
// and 5; FR-R03G0902-009, 010, 012; SC-R03G0902-004 … 007; research W6, W7; contracts/polar-waveglass-solver.md). The
// public checks of Polar Waveglass's solver output, the replay digest and the shared pipeline:
// - Certificates: every certificate of the small levels (each at most 4,096 settings; r03-g09-cx-single-lens and
//   r03-g09-cx-swept-shard included) is accepted by `verifyCertificate`, which returns the count of the solver suite's
//   brute force (`PolarSolverFixtures.brute(_:start:)`, `physicalJudge` only, never the solver); the listed solutions
//   equal the brute force's. fx-small is unique (1); r03-g09-r-twins (two equal lenses) has 2 solutions, the lenses
//   swapped. Refused: wrong domain sizes (size), a dead end that some completion solves (notViolated, at the root and
//   in place of every listed solution under every constraint number), a removed entry (gap), a repeated entry
//   (overlap), and listed solutions that do not solve (notSolved).
// - Contrast: every reported contrast is listed by `moves(in:)`, accepted by `apply`, does not solve, and its reason
//   equals `physicalJudge` of its setting; where witness moves + 1 ≤ budget and the level is not
//   `certifiedImpossible`, the witness actions, the contrast as one action and a commit give exactly
//   `failedCommit(reason)`. r03-g09-r-calm (one 1-petal lens, only its amplitude adjustable, a window wide enough for
//   every amplitude) reports no contrast.
// - Witness checks: `verify` is true for every witness within budget; false for a dropped move, a target off by one
//   twist, a witness needing more moves than the budget (fx-small with budget 2) and a `certifiedImpossible` level;
//   false for four moves where three suffice, though the play solves. `actions(for:)` gives the stated list.
// - Replay digest: a fixed 20-action list on r03-g09-fx-small (steps, a refused fixed-dial step, a stale tick, undo,
//   redo, restart, commits) has a pinned digest (RECORD rule); it equals `FingerprintChain.digest` of the fingerprints
//   collected here; one changed action changes it.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness moves (minLength 1, maxLength = move
//   count, nodeBudget 1,000,000) gives `valid` with shortest equal to the move count on at least 5 small levels;
//   `pipelineParts` gives (moves, moveCount, work).
//
// Pinning rule (tasks.md): while `pinnedDigest` is empty the digest test prints the computed digest and records an
// issue ("RECORD: pin …"); the lead pins the value after two agreeing host runs.
//
// Levels defined here (numbers confirmed by an independent exact model of the rim on 2026-12-11):
// - r03-g09-r-twins: base 66, two equal lenses (petals 1 fixed, amplitude 1 of 1, 2, twist 2 turning), gate spoke 0
//   (114 … 114), no shards, budget 12. 2,304 settings; exactly 2 solve: one lens at amplitude 1 and the other at
//   amplitude 2, both at twist 0 (vectors [0, 0, 1, 0] and [1, 0, 0, 0]); fewest moves 5.
// - r03-g09-r-calm: base 100, one lens (petals 1 fixed, amplitude 1 of 1, 2, twist 0 fixed), gate spoke 0
//   (110 … 140), budget 4. Both settings solve (crest 0 at 116 or 132): the start is trivial and no move fails.
// - fx-small started at petals 2, amplitude 3, twist 7 (`PolarWaveglassCounterexampleFixture.small`): 4 moves.
// - fx-small with budget 2 (r03-g09-r-tight) and fx-small marked `certifiedImpossible` (r03-g09-r-marked).
// Explicit types, plain loops; no mutating call inside an expectation.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PolarWaveglassCore

@Suite struct PolarWaveglassReplayTests {
    typealias Level = PolarWaveglassLevel
    typealias Rim = PolarWaveglassRim
    typealias Puzzle = PolarWaveglassPuzzle
    typealias Move = PolarWaveglassPuzzle.Move
    typealias Play = PolarWaveglassPlay
    typealias Action = PolarWaveglassAction
    typealias Reason = ActionRejected.Reason
    typealias Replay = PolarWaveglassReplay
    typealias Solver = PolarWaveglassSolver
    typealias LT = PolarWaveglassLevelTests
    typealias Fixture = PolarWaveglassCounterexampleFixture
    typealias F = PolarSolverFixtures

    /// The pinned digest of ``script()`` on r03-g09-fx-small. Empty until the lead pins the value printed by two
    /// agreeing host runs (T-R03G0902-009); the simulators must reproduce it.
    static let pinnedDigest: String = "50a7445dbae70b53822a7493fcb4b2c30ff80f2403aae3938e468d4c53283f64"

    // MARK: - Levels

    /// r03-g09-r-twins (file header): two equal lenses; 2 of 2,304 settings solve, the lenses swapped.
    static func twins() throws -> Level {
        let lens: Level.Lens = LT.lens(1, [1], 1, [1, 2], 2, turns: true)
        return try Level(id: "r03-g09-r-twins", base: 66, lenses: [lens, lens], gates: [LT.gate(0, 114, 114)],
                         shards: [], budget: 12)
    }

    /// r03-g09-r-calm (file header): both settings solve, so no move from the target fails.
    static func calm() throws -> Level {
        try Level(id: "r03-g09-r-calm", base: 100, lenses: [LT.lens(1, [1], 1, [1, 2], 0, turns: false)],
                  gates: [LT.gate(0, 110, 140)], shards: [], budget: 4)
    }

    /// The fx-small disk started at petals 2, amplitude 3, twist 7: 4 moves from its one solution.
    static func far() throws -> Level {
        try Fixture.small(petals: 2, amplitude: 3, twist: 7)
    }

    /// The small levels (each at most 4,096 settings): the R03-G09-01 fixtures within that size and the levels of
    /// this file.
    static func smallLevels() throws -> [Level] {
        var result: [Level] = []
        result.append(try LT.fxSmall())
        result.append(try LT.cxSingleLens())
        result.append(try LT.cxTwoModes())
        result.append(try LT.cxLongPetal())
        result.append(try LT.cxSweptShard())
        result.append(try LT.still())
        result.append(try LT.ring())
        result.append(try LT.trio())
        result.append(try Self.twins())
        result.append(try Self.calm())
        result.append(try Self.far())
        return result
    }

    /// The small levels with a solving setting, none marked `certifiedImpossible`.
    static func solvableLevels() throws -> [Level] {
        var result: [Level] = []
        result.append(try LT.fxSmall())
        result.append(try LT.cxTwoModes())
        result.append(try LT.cxLongPetal())
        result.append(try LT.still())
        result.append(try LT.ring())
        result.append(try Self.twins())
        result.append(try Self.calm())
        result.append(try Self.far())
        return result
    }

    // MARK: - Helpers

    /// The solving domain index vectors of `level` (odometer order) by the solver suite's one brute force.
    static func bruteSolutions(_ level: Level) -> [[Int]] {
        F.brute(level, start: level.startSetting).solutions
    }

    /// The fewest dial steps from the start to any of `solutions` (domain index vectors), or nil for none.
    static func fewest(_ level: Level, _ solutions: [[Int]]) -> Int? {
        var best: Int?
        for vector in solutions {
            guard let setting = Rim.setting(level, values: vector),
                  let steps = Rim.dialSteps(level, from: level.startSetting, to: setting) else { continue }
            if let current = best, current <= steps { continue }
            best = steps
        }
        return best
    }

    /// The domain size of every variable, written out here.
    static func sizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        for variable in Rim.variables(level) { result.append(Rim.domain(level, variable).count) }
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
    static func outcome(_ level: Level) throws -> (witness: PolarWitness?, certificate: ProductRefutation?) {
        let result: PolarSolverResult = try Solver.solve(level)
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
    static func witness(_ level: Level) throws -> PolarWitness? {
        try outcome(level).witness
    }

    /// The solver's certificate of `level`, or nil.
    static func certificate(_ level: Level) throws -> ProductRefutation? {
        try outcome(level).certificate
    }

    /// `witness` with its target and moves replaced, every other field kept.
    static func rebuilt(_ witness: PolarWitness, target: PolarSetting, moves: [Move]) -> PolarWitness {
        PolarWitness(target: target, moves: moves, changedVariables: witness.changedVariables,
                     solutionCount: witness.solutionCount, work: witness.work, contrast: witness.contrast,
                     certificate: witness.certificate, contradictsFlag: witness.contradictsFlag)
    }

    /// A hand-made witness of `moves` to `target` (no contrast, no certificate).
    static func handWitness(target: PolarSetting, moves: [Move]) -> PolarWitness {
        PolarWitness(target: target, moves: moves, changedVariables: 0, solutionCount: 1, work: 1, contrast: nil,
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

    /// The fx-small solution: lens 0 at petals 3, amplitude 1, twist 9; lens 1 fixed (1, 1, 23).
    static let smallSolution: PolarSetting = PolarSetting(petals: [3, 1], amplitudes: [1, 1], twists: [9, 23])

    // MARK: - Certificates (T-R03G0902-007, SC-R03G0902-004)

    @Test func certificatesProveTheBruteForceCount() throws {
        var checked: Int = 0
        var unique: Int = 0
        var multiple: Int = 0
        var none: Int = 0
        for level in try Self.smallLevels() {
            let expected: [[Int]] = Self.bruteSolutions(level)
            let found: (witness: PolarWitness?, certificate: ProductRefutation?) = try Self.outcome(level)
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
                #expect(witness.moveCount == Self.fewest(level, expected), "\(level.id): fewest moves")
            } else {
                #expect(expected.isEmpty, "\(level.id): no witness only when nothing solves")
            }
            if proven == 0 { none += 1 }
            if proven == 1 { unique += 1 }
            if proven >= 2 { multiple += 1 }
            checked += 1
        }
        #expect(checked == 11)
        #expect(unique >= 4)
        #expect(multiple >= 3)
        #expect(none >= 3)
    }

    @Test func uniqueMultiAndImpossibleLevelsAreProven() throws {
        let cases: [(Level, Int)] = [
            (try LT.fxSmall(), 1), (try Self.twins(), 2), (try LT.ring(), 2), (try Self.calm(), 2),
            (try LT.cxSingleLens(), 0), (try LT.cxSweptShard(), 0),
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
        // fx-small: variables (lens0.petals, lens0.amplitude, lens0.twist); petals 3 is index 1, amplitude 1 index 0.
        let small: ProductRefutation? = try Self.certificate(try LT.fxSmall())
        let smallExpected: [[Int]] = [[1, 0, 9]]
        #expect(small?.solutions == smallExpected)
        // r03-g09-r-twins: variables (lens0.amplitude, lens0.twist, lens1.amplitude, lens1.twist); the two equal
        // lenses swapped.
        let twins: ProductRefutation? = try Self.certificate(try Self.twins())
        let twinsExpected: [[Int]] = [[0, 0, 1, 0], [1, 0, 0, 0]]
        #expect(twins?.solutions == twinsExpected)
        // Counterexamples 1 and 3 are unsolvable, never a witness.
        for level in [try LT.cxSingleLens(), try LT.cxSweptShard()] {
            let result: PolarSolverResult = try Solver.solve(level)
            if case .unsolvable = result {} else { Issue.record("\(level.id) must be unsolvable, got \(result)") }
        }
    }

    @Test func wrongDomainSizesAreRefused() throws {
        let small: Level = try LT.fxSmall()
        guard let certificate = try Self.certificate(small), let single = try Self.certificate(try LT.cxSingleLens())
        else {
            Issue.record("no certificate")
            return
        }
        // Another level's certificate.
        let error: RefutationError? = Self.refusal(small, single)
        if case .size = error {} else { Issue.record("expected a size refusal, got \(String(describing: error))") }
        #expect(error?.reasonCode == "vc.refutation.size")
        // One variable more, and the twist ring one shorter.
        let extra: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes + [1],
                                                         entries: certificate.entries)
        if case .size = Self.refusal(small, extra) {} else { Issue.record("expected a size refusal (extra)") }
        var shorter: [Int] = certificate.domainSizes
        shorter[shorter.count - 1] -= 1
        let short: ProductRefutation = ProductRefutation(domainSizes: shorter, entries: certificate.entries)
        if case .size = Self.refusal(small, short) {} else { Issue.record("expected a size refusal (short)") }
    }

    @Test func deadEndThatSomeCompletionSolvesIsRefused() throws {
        // The root of fx-small: no adjustable lens decided, every gate's interval meets its window, and the
        // completion (3, 1, 9) solves, so no constraint is violated there.
        let small: Level = try LT.fxSmall()
        let sizes: [Int] = Self.sizes(small)
        for constraint in -1...Rim.constraintCount(small) {
            let root: ProductRefutation = ProductRefutation(domainSizes: sizes, entries: [.deadEnd(
                prefix: [], constraint: constraint)])
            let error: RefutationError? = Self.refusal(small, root)
            #expect(error == RefutationError.notViolated(entry: 0), "root, constraint \(constraint)")
            #expect(error?.reasonCode == "vc.refutation.notViolated")
        }
    }

    @Test func deadEndHidingASolutionIsRefused() throws {
        var tampered: Int = 0
        for level in [try LT.fxSmall(), try Self.twins(), try LT.ring()] {
            guard let certificate = try Self.certificate(level), let listed = Self.firstSolution(certificate) else {
                Issue.record("\(level.id): no certificate with a listed solution")
                continue
            }
            for constraint in -1...Rim.constraintCount(level) {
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
        for level in [try LT.fxSmall(), try LT.cxSingleLens(), try Self.twins()] {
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
        for level in [try LT.fxSmall(), try LT.cxSingleLens(), try Self.twins()] {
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
        for level in [try LT.fxSmall(), try LT.cxSweptShard(), try LT.cxSingleLens()] {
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

    // MARK: - Contrast (T-R03G0902-007, SC-R03G0902-005)

    @Test func contrastIsAFailingMoveWithThePhysicalReason() throws {
        var contrasts: Int = 0
        var failed: Int = 0
        for level in try Self.solvableLevels() {
            guard let found = try Self.witness(level) else {
                Issue.record("\(level.id): solvable")
                continue
            }
            let puzzle: Puzzle = Puzzle(level: level)
            guard let contrast = found.contrast else {
                // No contrast: every accepted move from the target still solves.
                for move in puzzle.moves(in: found.target) {
                    guard let next = puzzle.apply(move, to: found.target) else { continue }
                    #expect(Rim.physicalJudge(level, next) == .solved, "\(level.id): \(move) still solves")
                }
                continue
            }
            let listed: [Move] = puzzle.moves(in: found.target)
            #expect(listed.contains(contrast.move), "\(level.id): the contrast is a listed move")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is accepted by apply")
                continue
            }
            let judged: PolarJudgement = Rim.physicalJudge(level, moved)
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
        #expect(contrasts >= 6)
        #expect(failed >= 6)
    }

    @Test func calmLevelReportsNoContrast() throws {
        let level: Level = try Self.calm()
        let result: PolarSolverResult = try Solver.solve(level)
        guard case .trivial(let found) = result else {
            Issue.record("r03-g09-r-calm solves at its start, got \(result)")
            return
        }
        #expect(found.moves.isEmpty)
        #expect(found.moveCount == 0)
        #expect(found.target == level.startSetting)
        #expect(found.contrast == nil, "no contrast")
        let puzzle: Puzzle = Puzzle(level: level)
        let moves: [Move] = puzzle.moves(in: level.startSetting)
        #expect(moves.count == 2, "amplitude +1 and −1")
        for move in moves {
            guard let next = puzzle.apply(move, to: level.startSetting) else {
                Issue.record("\(move) is accepted")
                continue
            }
            #expect(Rim.physicalJudge(level, next) == .solved, "\(move) still solves")
        }
        #expect(Replay.verify(level, witness: found), "a commit at the start solves")
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: found) == commitOnly)
    }

    // MARK: - Witness checks (T-R03G0902-007, FR-R03G0902-009)

    @Test func everyWitnessWithinBudgetVerifies() throws {
        var verified: Int = 0
        var levels: [Level] = try Self.solvableLevels()
        levels.append(try LT.base(id: "r03-g09-r-tight", budget: 2))
        levels.append(try LT.base(id: "r03-g09-r-marked", certifiedImpossible: true))
        for level in levels {
            guard let found = try Self.witness(level) else {
                Issue.record("\(level.id): physically solvable")
                continue
            }
            let expected: Bool = found.moveCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            let reached: PolarSetting? = PuzzleReplay.replayed(Puzzle(level: level), moves: found.moves,
                                                               from: level.startSetting)
            #expect(reached == found.target, "\(level.id): the moves reach the target")
        }
        #expect(verified == 8)
    }

    @Test func tamperedWitnessesDoNotVerify() throws {
        var tampered: Int = 0
        for level in try Self.solvableLevels() {
            guard let found = try Self.witness(level), !found.moves.isEmpty,
                  Replay.verify(level, witness: found) else { continue }
            var dropped: [Move] = found.moves
            dropped.removeLast()
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: found.target, moves: dropped)),
                    "\(level.id): one move dropped")
            var first: Int = -1
            for index in 0..<level.lenses.count where level.lenses[index].twistAdjustable && first < 0 {
                first = index
            }
            if first < 0 { continue }
            var target: PolarSetting = found.target
            target.twists[first] = (target.twists[first] + 1) % PolarWaveglassLevel.spokes
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: target, moves: found.moves)),
                    "\(level.id): target off by one twist")
            tampered += 1
        }
        #expect(tampered >= 6)
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() throws {
        // fx-small needs 3 moves; with a budget of 2 the play refuses the third.
        let tight: Level = try LT.base(id: "r03-g09-r-tight", budget: 2)
        guard let found = try Self.witness(tight) else {
            Issue.record("r03-g09-r-tight is solvable")
            return
        }
        #expect(found.moveCount == 3)
        #expect(found.moveCount > tight.budget)
        #expect(!Replay.verify(tight, witness: found))
        var play: Play = Play(level: tight)
        var reasons: [Reason] = []
        for action in Replay.actions(for: found) {
            if case .failure(let rejection) = play.apply(action) { reasons.append(rejection.reason) }
        }
        let expectedReasons: [Reason] = [.budgetExhausted]
        #expect(reasons == expectedReasons)
        #expect(play.outcome != .solved)
        let roomy: Level = try LT.base(id: "r03-g09-r-tight", budget: 3)
        #expect(Replay.verify(roomy, witness: found))
    }

    @Test func impossibleMarkedLevelDoesNotVerify() throws {
        let small: Level = try LT.fxSmall()
        guard let found = try Self.witness(small) else {
            Issue.record("fx-small is solvable")
            return
        }
        #expect(Replay.verify(small, witness: found))
        let marked: Level = try LT.base(id: "r03-g09-r-marked", certifiedImpossible: true)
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
        let level: Level = try LT.fxSmall()
        let moves: [Move] = [F.m(0, .petals, -1), F.m(0, .amplitude, -1), F.m(0, .twist, -1)]
        let short: PolarWitness = Self.handWitness(target: Self.smallSolution, moves: moves)
        let expected: [Action] = [
            .step(control: "lens0.petals", direction: -1, tick: 1),
            .step(control: "lens0.amplitude", direction: -1, tick: 2),
            .step(control: "lens0.twist", direction: -1, tick: 3), .commit(tick: 4),
        ]
        #expect(Replay.actions(for: short) == expected)
        #expect(Replay.verify(level, witness: short))
        // Four moves (petals 4 → 2 → 3 the long way round) where three suffice: refused by the count, though the play
        // solves.
        let around: [Move] = [F.m(0, .petals, 1), F.m(0, .petals, 1), F.m(0, .amplitude, -1), F.m(0, .twist, -1)]
        let long: PolarWitness = Self.handWitness(target: Self.smallSolution, moves: around)
        #expect(long.moveCount == 4)
        #expect(!Replay.verify(level, witness: long))
        var play: Play = Play(level: level)
        for action in Replay.actions(for: long) { _ = play.apply(action) }
        #expect(play.outcome == .solved)
        // No moves: only a commit, of a start that does not solve.
        let none: PolarWitness = Self.handWitness(target: level.startSetting, moves: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: none) == commitOnly)
        #expect(!Replay.verify(level, witness: none))
        // A target that is not a board (twist 24) or has the wrong length never verifies.
        let offBoard: PolarWitness = Self.handWitness(
            target: PolarSetting(petals: [3, 1], amplitudes: [1, 1], twists: [24, 23]), moves: moves)
        #expect(!Replay.verify(level, witness: offBoard))
        let shortTarget: PolarWitness = Self.handWitness(
            target: PolarSetting(petals: [3], amplitudes: [1, 1], twists: [9, 23]), moves: moves)
        #expect(!Replay.verify(level, witness: shortTarget))
    }

    // MARK: - Replay digest (T-R03G0902-009, FR-R03G0902-010)

    /// The fixed 20 actions on r03-g09-fx-small (lens 0 starts at petals 4 of 2, 3, 4, amplitude 2 of 1, 2, 3,
    /// twist 10; lens 1 fixed; budget 6; only (3, 1, 9) solves). Comments give lens 0's (petals, amplitude, twist)
    /// and the moves spent; 7 are refused.
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.step(control: "lens0.petals", direction: -1, tick: 1))     // 0: (3, 2, 10); 1 move
        s.append(.step(control: "lens1.twist", direction: 1, tick: 2))       // 1: refused: fixedDial
        s.append(.step(control: "lens0.twist", direction: -1, tick: 2))      // 2: (3, 2, 9); 2
        s.append(.commit(tick: 3))                                           // 3: failedCommit
        s.append(.step(control: "lens0.amplitude", direction: -1, tick: 3))  // 4: refused: staleTick
        s.append(.step(control: "lens0.amplitude", direction: 2, tick: 4))   // 5: refused: badDirection
        s.append(.undo(tick: 4))                                             // 6: (3, 2, 10); 1, open
        s.append(.redo(tick: 5))                                             // 7: (3, 2, 9); 2
        s.append(.undo(tick: 6))                                             // 8: (3, 2, 10); 1
        s.append(.step(control: "lens0.twist", direction: -1, tick: 7))      // 9: (3, 2, 9); 2
        s.append(.step(control: "lens9.petals", direction: 1, tick: 8))      // 10: refused: unknownControl
        s.append(.restart(tick: 8))                                          // 11: the start, 0 moves
        s.append(.undo(tick: 9))                                             // 12: (3, 2, 9); 2
        s.append(.redo(tick: 10))                                            // 13: the start, 0
        s.append(.undo(tick: 11))                                            // 14: (3, 2, 9); 2
        s.append(.step(control: "lens0.amplitude", direction: -1, tick: 12)) // 15: (3, 1, 9); 3
        s.append(.commit(tick: 13))                                          // 16: solved
        s.append(.step(control: "lens0.petals", direction: 1, tick: 14))     // 17: refused: levelEnded
        s.append(.undo(tick: 15))                                            // 18: refused: levelEnded
        s.append(.commit(tick: 16))                                          // 19: refused: levelEnded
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
        let level: Level = try LT.fxSmall()
        let actions: [Action] = Self.script()
        #expect(actions.count == 20)
        var play: Play = Play(level: level)
        var refused: [Int] = []
        var reasons: [Reason] = []
        for index in 0..<actions.count {
            if case .failure(let rejection) = play.apply(actions[index]) {
                refused.append(index)
                reasons.append(rejection.reason)
            }
            if index == 3 {
                let committed: PolarSetting = PolarSetting(petals: [3, 1], amplitudes: [2, 1], twists: [9, 23])
                #expect(play.setting == committed)
                #expect(play.moves == 2)
                let judged: PolarJudgement = Rim.physicalJudge(level, committed)
                #expect(judged != .solved)
                #expect(play.outcome == .failedCommit(judged), "the first commit fails")
            }
            if index == 9 {
                #expect(play.setting == PolarSetting(petals: [3, 1], amplitudes: [2, 1], twists: [9, 23]))
                #expect(play.moves == 2)
            }
            if index == 13 {
                #expect(play.setting == level.startSetting, "redo of the restart")
                #expect(play.moves == 0)
            }
            if index == 16 {
                #expect(play.outcome == .solved, "the second commit solves")
            }
        }
        let expectedRefused: [Int] = [1, 4, 5, 10, 17, 18, 19]
        #expect(refused == expectedRefused)
        let expectedReasons: [Reason] = [.fixedDial, .staleTick, .badDirection, .unknownControl, .levelEnded,
                                         .levelEnded, .levelEnded]
        #expect(reasons == expectedReasons)
        #expect(play.setting == Self.smallSolution)
        #expect(play.moves == 3)
        #expect(play.outcome == .solved)
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try LT.fxSmall()
        let hash: String = Replay.digest(level, actions: Self.script())
        #expect(hash.count == 64)
        if Self.pinnedDigest.isEmpty {
            print("PolarWaveglassReplayTests pin digest: \(hash)")
            Issue.record("RECORD: pin PolarWaveglassReplayTests.pinnedDigest = \(hash)")
        } else {
            #expect(hash == Self.pinnedDigest, "pinned replay digest")
        }
    }

    @Test func digestEqualsTheChainOfCollectedFingerprints() throws {
        let level: Level = try LT.fxSmall()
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
        #expect(lines[2] == lines[1], "refused fixed dial")
        #expect(lines[5] == lines[4], "refused stale tick")
        #expect(lines[6] == lines[4], "refused bad direction")
        #expect(lines[4] != lines[3], "the failed commit changes the outcome")
        #expect(lines[7] == lines[1], "undo back to one move at (3, 2, 10), open")
        #expect(lines[8] == lines[3], "redo to two moves at (3, 2, 9)")
        #expect(lines[10] == lines[3], "the same step again reaches the same state")
        #expect(lines[12] == lines[0], "restart is the start")
        #expect(lines[13] == lines[15], "undo after a restart and after a redo of it reach the same state")
        #expect(lines[20] == lines[17], "nothing changes after the level ends")
        let empty: String = Replay.digest(level, actions: [])
        let emptyExpected: String = StableHash.sha256Hex(Array((Play(level: level).fingerprint + "\n").utf8))
        #expect(empty == emptyExpected)
    }

    @Test func digestChangesWithOneAction() throws {
        let level: Level = try LT.fxSmall()
        let actions: [Action] = Self.script()
        let first: String = Replay.digest(level, actions: actions)
        let again: String = Replay.digest(level, actions: actions)
        #expect(again == first)
        var changed: [Action] = actions
        changed[0] = .step(control: "lens0.petals", direction: 1, tick: 1)
        let changedDigest: String = Replay.digest(level, actions: changed)
        #expect(changedDigest != first)
        var late: [Action] = actions
        late[15] = .step(control: "lens0.amplitude", direction: 1, tick: 12)
        let lateDigest: String = Replay.digest(level, actions: late)
        #expect(lateDigest != first)
    }

    // MARK: - Shared pipeline (T-R03G0902-009, FR-R03G0902-012, SC-R03G0902-007)

    @Test func certifyAgreesWithWitnesses() throws {
        var certified: Int = 0
        for level in try Self.solvableLevels() {
            guard let found = try Self.witness(level), found.moveCount >= 1 else { continue }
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
        #expect(certified >= 5)
    }

    @Test func pipelinePartsCarryMovesCountAndWork() throws {
        var checked: Int = 0
        for level in try Self.solvableLevels() {
            guard let found = try Self.witness(level) else { continue }
            let parts: (solution: [Move], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.moves, "\(level.id): solution")
            #expect(parts.shortest == found.moveCount, "\(level.id): shortest")
            #expect(parts.shortest == found.moves.count, "\(level.id): shortest is the move count")
            #expect(parts.explored == found.work, "\(level.id): explored")
            checked += 1
        }
        #expect(checked == 8)
    }
}
