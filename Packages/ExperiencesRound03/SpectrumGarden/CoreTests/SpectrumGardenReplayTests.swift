// SpectrumGardenReplayTests — feature R03-G13-02 T-R03G1302-005 and T-R03G1302-007 (agent B) (User Stories 3, 4
// and 5; FR-R03G1302-009, 010, 012; SC-R03G1302-004, 005, 007; research S5; contracts/spectrum-garden-solver.md).
// The public checks of Spectrum Garden's solver output, the replay digest and the shared pipeline:
// - Certificates: every certificate of the small levels (the R03-G13-01 fixtures of at most 4,096 settings, so
//   r03-g13-cx-twins, cx-shadow and cx-wrap included, then the solver suite's sf-* levels and its counterexamples
//   cx-turn-down, cx-together, cx-root and cx-still) is accepted by `verifyCertificate`, which returns the count of the
//   solver suite's brute force (`GardenSolverFixtures.brute`, `physicalJudge` only, never the solver). fx-small, pair,
//   belt and star are unique (1), cx-wrap has 12 solutions, cx-still 10, cx-twins, cx-shadow and cx-root 0 (cx-root
//   refuted at the root). Refused: wrong domain sizes (size: another level's, one variable more, a ring of 11), a dead
//   end that some completion solves (notViolated, at the root and in place of a listed solution under every
//   constraint number), a removed entry (gap), a repeated entry (overlap), and listed solutions that do not solve
//   (notSolved).
// - Contrast: every reported contrast is listed by `moves(in:)`, accepted by `apply`, does not solve, and its reason
//   equals `physicalJudge` of its setting; where witness turns + 1 ≤ budget and the level is not
//   `certifiedImpossible`, the witness actions, the contrast as one action and a commit give exactly
//   `failedCommit(reason)`. On fx-small the contrast is r0c0 +1 with mismatched(closed: [1], stray: [])
//   ("mismatched:1:"); on cx-together r0c0 +1 with mismatched(closed: [1], stray: [3]) ("mismatched:1:3").
// - Witness checks: `verify` is true for every witness within budget; false for a dropped turn, a target off by one
//   hue, a witness needing more turns than the budget (fx-small with budget 4) and a `certifiedImpossible` level;
//   false for seven turns where five suffice, though the play solves; false for targets that are not boards.
//   `actions(for:in:)` gives the stated list.
// - Replay digest: the plan's 20-action list on r03-g13-fx-small (clarify Q6) has a pinned digest (RECORD rule) and
//   each action's accept or refusal kind equals the plan's table; the digest equals `FingerprintChain.digest` of the
//   fingerprints collected here; one changed action (action 17 with −1) changes it.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness turns (uniqueness `.none`, minLength 1,
//   maxLength = turn count, nodeBudget 1,000,000) gives `valid` with shortest equal to the turn count on every small
//   unique level, at least 5; `pipelineParts` gives (turns, turn count, work).
//
// Pinning rule (tasks.md): while `pinnedDigest` is "RECORD" the digest test prints the computed digest and records an
// issue (`GardenFixtures.checkPin`, the line "SpectrumGardenCoreTests pin replay digest: …"); the lead pins the value
// after two agreeing host runs.
//
// Levels defined here: fx-small with budget 4 (sg-r-tight; its witness needs 5 turns) and fx-small marked
// `certifiedImpossible` (sg-r-marked), both from the R03-G13-01 fixture values. The brute force and the turn builder
// are the solver suite's (`GardenSolverFixtures`, written in parallel by another agent); none is written here.
// GardenSolverFixtures members used (ASSUMES, to reconcile with the solver test file):
//   - `small()` (throwing or not) -> [SpectrumGardenLevel]: the sf-* levels (fixture ids may repeat; deduped)
//   - `cxTurnDown()`, `cxTogether()`, `cxRoot()`, `cxStill()` (throwing or not) -> SpectrumGardenLevel
//   - `brute(_ level:, start: GardenSetting)` (throwing or not) -> a value with an Int member `count`
//   - `turn(_ bed: Int, _ direction: Int) -> DialTurn` (non-optional)
// Explicit types, plain loops; no mutating call inside an expectation.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SpectrumGardenCore

@Suite struct SpectrumGardenReplayTests {
    typealias Level = SpectrumGardenLevel
    typealias Light = SpectrumGardenLight
    typealias Puzzle = SpectrumGardenPuzzle
    typealias Play = SpectrumGardenPlay
    typealias Action = SpectrumGardenAction
    typealias Reason = ActionRejected.Reason
    typealias Replay = SpectrumGardenReplay
    typealias Solver = SpectrumGardenSolver
    typealias F = GardenFixtures
    typealias SF = GardenSolverFixtures

    /// The pinned digest of ``script()`` on r03-g13-fx-small. "RECORD" until the lead pins the value printed by two
    /// agreeing host runs (T-R03G1302-007); the simulators must reproduce it.
    static let pinnedDigest: String = "a02e91de20784431aa7169f2198f16dce173ef39e288e8e479e8238313058ccf"

    /// The most settings a small level may have here.
    static let settingLimit: Int = 4_096

    // MARK: - Levels

    /// r03-g13-fx-small with another id, budget or flag (the fixture's values otherwise).
    static func smallVariant(id: String, budget: Int, certifiedImpossible: Bool) throws -> Level {
        try Level(id: id, rows: 3, columns: 3, lamps: [0, 2, 4, 6, 8], flowers: [1, 3, 5, 7],
                  lampHues: [10, 2, 1, 7, 5], pinned: [4, 8], blooms: [1, 5, 4, 3], pattern: [1, 5, 7],
                  panes: [5, 8, 4, 2, 0, 5, 2, 8, 11, 2, 0, 3], budget: budget,
                  certifiedImpossible: certifiedImpossible)
    }

    /// fx-small with budget 4: its witness needs 5 turns, so the play refuses the fifth.
    static func tight(budget: Int = 4) throws -> Level {
        try smallVariant(id: "sg-r-tight", budget: budget, certifiedImpossible: false)
    }

    /// fx-small marked `certifiedImpossible`: physically solvable, but every commit ends `impossible`.
    static func marked() throws -> Level {
        try smallVariant(id: "sg-r-marked", budget: 9, certifiedImpossible: true)
    }

    /// The small levels: the R03-G13-01 fixtures of at most ``settingLimit`` settings, then the solver suite's small
    /// levels and its four counterexamples whose ids are not already listed.
    static func smallLevels() throws -> [Level] {
        var result: [Level] = []
        var seen: Set<String> = []
        let fixtures: [Level] = try F.fixtures()
        for index in 0..<fixtures.count where F.settingCounts[index] <= Self.settingLimit {
            result.append(fixtures[index])
            seen.insert(fixtures[index].id)
        }
        // ASSUMES: GardenSolverFixtures.small() returns [SpectrumGardenLevel]; the cx* builders one level each.
        var more: [Level] = try SF.small()
        more.append(try SF.cxTurnDown())
        more.append(try SF.cxTogether())
        more.append(try SF.cxRoot())
        more.append(try SF.cxStill())
        for level in more where !seen.contains(level.id) && level.settingCount <= Self.settingLimit {
            result.append(level)
            seen.insert(level.id)
        }
        return result
    }

    // MARK: - Helpers

    /// The number of solving settings of `level` by the solver suite's one brute force.
    static func bruteCount(_ level: Level) throws -> Int {
        // ASSUMES: GardenSolverFixtures.brute(_:start:) returns a value with an Int member `count`.
        try SF.brute(level, start: level.startSetting).count
    }

    /// The dial turn of bed `bed` by `direction` (the solver suite's builder).
    static func turn(_ bed: Int, _ direction: Int) -> DialTurn {
        // ASSUMES: GardenSolverFixtures.turn(_:_:) -> DialTurn, non-optional and non-throwing.
        SF.turn(bed, direction)
    }

    /// Every hue vector of `count` variables in odometer order (last index fastest); [[]] for no variables.
    static func vectors(_ count: Int) -> [[Int]] {
        var result: [[Int]] = []
        var current: [Int] = Array(repeating: 0, count: count)
        while true {
            result.append(current)
            var position: Int = count - 1
            while position >= 0 {
                current[position] += 1
                if current[position] < Light.domainSize { break }
                current[position] = 0
                position -= 1
            }
            if position < 0 { return result }
        }
    }

    /// The domain sizes of `level`, written out here: 12 per turnable lamp.
    static func sizes(_ level: Level) -> [Int] {
        Array(repeating: 12, count: level.turnableLamps.count)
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
    static func rebuilt(_ witness: GardenWitness, target: GardenSetting, moves: [DialTurn]) -> GardenWitness {
        GardenWitness(target: target, moves: moves, changedVariables: witness.changedVariables,
                      solutionCount: witness.solutionCount, work: witness.work, contrast: witness.contrast,
                      certificate: witness.certificate, contradictsFlag: witness.contradictsFlag)
    }

    /// A hand-made witness of `moves` to `target` (no contrast, no certificate).
    static func handWitness(target: GardenSetting, moves: [DialTurn]) -> GardenWitness {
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

    // MARK: - Certificates (T-R03G1302-005, SC-R03G1302-004)

    @Test func certificatesProveTheBruteForceCount() throws {
        var checked: Int = 0
        var unique: Int = 0
        var multiple: Int = 0
        var none: Int = 0
        for level in try Self.smallLevels() {
            let expected: Int = try Self.bruteCount(level)
            let found: (witness: GardenWitness?, certificate: ProductRefutation?) = try Self.outcome(level)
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
        // Seven R03-G13-01 fixtures of at most 4,096 settings, the sf-* levels and the four counterexamples.
        #expect(checked >= 15)
        #expect(unique >= 5)
        #expect(multiple >= 2)
        #expect(none >= 3)
    }

    @Test func uniqueMultiAndImpossibleLevelsAreProven() throws {
        let cases: [(Level, Int)] = [
            (try F.fxSmall(), 1), (try F.pair(), 1), (try F.belt(), 1), (try F.star(), 1), (try F.cxWrap(), 12),
            (try SF.cxStill(), 10), (try F.cxTwins(), 0), (try F.cxShadow(), 0), (try SF.cxRoot(), 0),
        ]
        for (level, count) in cases {
            let brute: Int = try Self.bruteCount(level)
            #expect(brute == count, "\(level.id): brute force")
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == count, "\(level.id)")
        }
        // fx-small: variables r0c0, r0c2, r2c0 (beds 0, 2, 6); the solution hues 1, 0, 7.
        let small: ProductRefutation? = try Self.certificate(try F.fxSmall())
        let smallExpected: [[Int]] = [[1, 0, 7]]
        #expect(small?.solutions == smallExpected)
        let smallSizes: [Int] = [12, 12, 12]
        #expect(Self.sizes(try F.fxSmall()) == smallSizes)
        // cx-root is refuted at the root: one dead end with the empty prefix.
        let root: ProductRefutation? = try Self.certificate(try SF.cxRoot())
        #expect(root?.entries.count == 1, "cx-root: a single entry")
        if case .deadEnd(let prefix, _)? = root?.entries.first {
            #expect(prefix.isEmpty, "cx-root: refuted at the root")
        } else {
            Issue.record("cx-root: the entry is a dead end")
        }
        // The impossible levels are unsolvable, never a witness; cx-twins and cx-shadow carry the flag.
        for level in [try F.cxTwins(), try F.cxShadow(), try SF.cxRoot()] {
            let result: GardenSolverResult = try Solver.solve(level)
            if case .unsolvable = result {} else { Issue.record("\(level.id) must be unsolvable, got \(result)") }
        }
        let twins: Level = try F.cxTwins()
        let shadow: Level = try F.cxShadow()
        #expect(twins.certifiedImpossible, "cx-twins carries the flag")
        #expect(shadow.certifiedImpossible, "cx-shadow carries the flag")
    }

    @Test func wrongDomainSizesAreRefused() throws {
        let small: Level = try F.fxSmall()
        guard let certificate = try Self.certificate(small), let other = try Self.certificate(try F.cxTwins())
        else {
            Issue.record("no certificate")
            return
        }
        // Another level's certificate (cx-twins: sizes 12, 12).
        let error: RefutationError? = Self.refusal(small, other)
        if case .size = error {} else { Issue.record("expected a size refusal, got \(String(describing: error))") }
        #expect(error?.reasonCode == "vc.refutation.size")
        // One variable more, and the last ring one shorter.
        let extra: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes + [12],
                                                         entries: certificate.entries)
        if case .size = Self.refusal(small, extra) {} else { Issue.record("expected a size refusal (extra)") }
        var shorter: [Int] = certificate.domainSizes
        shorter[shorter.count - 1] -= 1
        let short: ProductRefutation = ProductRefutation(domainSizes: shorter, entries: certificate.entries)
        if case .size = Self.refusal(small, short) {} else { Issue.record("expected a size refusal (short)") }
    }

    @Test func deadEndThatSomeCompletionSolvesIsRefused() throws {
        // The root of fx-small: every flower touches a turnable lamp, so none is decided, and the completion
        // (hues 1, 0, 7) solves: no constraint is violated there.
        let small: Level = try F.fxSmall()
        let sizes: [Int] = Self.sizes(small)
        for constraint in -1...Light.constraintCount(small) {
            let root: ProductRefutation = ProductRefutation(domainSizes: sizes, entries: [.deadEnd(
                prefix: [], constraint: constraint)])
            let error: RefutationError? = Self.refusal(small, root)
            #expect(error == RefutationError.notViolated(entry: 0), "root, constraint \(constraint)")
            #expect(error?.reasonCode == "vc.refutation.notViolated")
        }
    }

    @Test func deadEndHidingASolutionIsRefused() throws {
        var tampered: Int = 0
        for level in [try F.fxSmall(), try F.cxWrap(), try F.belt()] {
            guard let certificate = try Self.certificate(level), let listed = Self.firstSolution(certificate) else {
                Issue.record("\(level.id): no certificate with a listed solution")
                continue
            }
            for constraint in -1...Light.constraintCount(level) {
                var entries: [RefutationEntry] = certificate.entries
                entries[listed.index] = .deadEnd(prefix: listed.setting, constraint: constraint)
                let changed: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes,
                                                                   entries: entries)
                #expect(Self.refusal(level, changed) == RefutationError.notViolated(entry: listed.index),
                        "\(level.id): constraint \(constraint)")
                tampered += 1
            }
        }
        // Constraints −1 … 2 on three levels.
        #expect(tampered == 12)
    }

    @Test func gapIsRefused() throws {
        var checked: Int = 0
        for level in [try F.fxSmall(), try F.cxTwins(), try F.cxWrap()] {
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
        for level in [try F.fxSmall(), try F.cxTwins(), try F.cxWrap()] {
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
        for level in [try F.fxSmall(), try F.cxTwins(), try F.cxShadow()] {
            guard let certificate = try Self.certificate(level), let dead = Self.firstDeadEnd(certificate) else {
                Issue.record("\(level.id): a certificate with a dead end")
                continue
            }
            let rest: Int = certificate.domainSizes.count - dead.prefix.count
            var entries: [RefutationEntry] = certificate.entries
            entries.remove(at: dead.index)
            var insert: Int = dead.index
            for tail in Self.vectors(rest) {
                entries.insert(.solution(dead.prefix + tail), at: insert)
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

    // MARK: - Contrast (T-R03G1302-005, SC-R03G1302-005)

    @Test func contrastIsAFailingTurnWithThePhysicalReason() throws {
        var contrasts: Int = 0
        var failed: Int = 0
        for level in try Self.smallLevels() {
            guard let found = try Self.witness(level) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            guard let contrast = found.contrast else {
                // No contrast: every turn from the target still solves.
                for move in puzzle.moves(in: found.target) {
                    guard let next = puzzle.apply(move, to: found.target) else { continue }
                    #expect(Light.physicalJudge(level, next) == .solved, "\(level.id): \(move) still solves")
                }
                continue
            }
            let listed: [DialTurn] = puzzle.moves(in: found.target)
            #expect(listed.contains(contrast.move), "\(level.id): the contrast is a listed turn")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is accepted by apply")
                continue
            }
            let judged: GardenJudgement = Light.physicalJudge(level, moved)
            #expect(judged != .solved, "\(level.id): the contrast does not solve")
            #expect(judged == contrast.reason, "\(level.id): reason of the physical judgement")
            contrasts += 1
            var actions: [Action] = Replay.actions(for: found, in: level)
            actions.removeLast()
            let n: Int = actions.count
            actions.append(Replay.action(contrast.move, in: level, tick: n + 1))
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
            } else if level.certifiedImpossible {
                #expect(play.outcome == .impossible, "\(level.id): a flagged level commits impossible")
            } else {
                // The witness spends the budget, so the play refuses the contrast turn (budgetExhausted).
                #expect(refused >= 1, "\(level.id): the turn past the budget is refused")
            }
        }
        #expect(contrasts >= 5)
        #expect(failed >= 5)
    }

    @Test func smallFixtureContrastIsCornerLampUp() throws {
        let level: Level = try F.fxSmall()
        guard let found = try Self.witness(level), let contrast = found.contrast else {
            Issue.record("fx-small has a witness with a contrast")
            return
        }
        #expect(found.target == F.fxSolution)
        #expect(contrast.move == Self.turn(0, 1), "r0c0 +1, the first turn of the list")
        let reason: GardenJudgement = .mismatched(closed: [1], stray: [])
        #expect(contrast.reason == reason)
        #expect(contrast.reason.canonicalText == "mismatched:1:")
        var actions: [Action] = Replay.actions(for: found, in: level)
        actions.removeLast()
        actions.append(.turn(lamp: "r0c0", direction: 1, tick: 6))
        actions.append(.commit(tick: 7))
        var play: Play = Play(level: level)
        for action in actions { _ = play.apply(action) }
        #expect(play.outcome == .failedCommit(reason))
        #expect(play.moves == 6)
    }

    @Test func togetherContrastHasAClosedAndAStrayFlower() throws {
        let level: Level = try SF.cxTogether()
        guard let found = try Self.witness(level), let contrast = found.contrast else {
            Issue.record("cx-together has a witness with a contrast")
            return
        }
        #expect(contrast.move == Self.turn(0, 1), "r0c0 +1")
        let reason: GardenJudgement = .mismatched(closed: [1], stray: [3])
        #expect(contrast.reason == reason)
        #expect(contrast.reason.canonicalText == "mismatched:1:3")
        guard let moved = Puzzle(level: level).apply(contrast.move, to: found.target) else {
            Issue.record("the contrast applies")
            return
        }
        #expect(Light.physicalJudge(level, moved) == reason)
    }

    // MARK: - Witness checks (T-R03G1302-005, FR-R03G1302-009)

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
            #expect(reached == found.target, "\(level.id): the turns reach the target")
            #expect(Puzzle(level: level).isBoard(found.target), "\(level.id): the target is a board")
            #expect(Replay.turnCount(from: level.startSetting, to: found.target) == found.moveCount,
                    "\(level.id): the ring distance sum")
        }
        // fx-small, cx-wrap, pair, belt, star and the solvable sf-* levels at least.
        #expect(verified >= 5)
    }

    @Test func tamperedWitnessesDoNotVerify() throws {
        var tampered: Int = 0
        for level in try Self.smallLevels() {
            guard let found = try Self.witness(level), !found.moves.isEmpty,
                  Replay.verify(level, witness: found) else { continue }
            var dropped: [DialTurn] = found.moves
            dropped.removeLast()
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: found.target, moves: dropped)),
                    "\(level.id): one turn dropped")
            let variables: [Int] = Light.variables(level)
            guard let first = variables.first, let index = level.lamps.firstIndex(of: first) else { continue }
            var target: GardenSetting = found.target
            target.hues[index] = (target.hues[index] + 1) % 12
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: target, moves: found.moves)),
                    "\(level.id): target off by one hue")
            tampered += 1
        }
        #expect(tampered >= 5)
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() throws {
        // fx-small needs 5 turns; with a budget of 4 the play refuses the fifth.
        let tight: Level = try Self.tight()
        guard let found = try Self.witness(tight) else {
            Issue.record("sg-r-tight is solvable")
            return
        }
        #expect(found.moveCount == 5)
        #expect(found.moveCount > tight.budget)
        #expect(!Replay.verify(tight, witness: found))
        let reached: GardenSetting? = PuzzleReplay.replayed(Puzzle(level: tight), moves: found.moves,
                                                            from: tight.startSetting)
        #expect(reached == found.target, "the puzzle check still holds")
        var play: Play = Play(level: tight)
        var reasons: [Reason] = []
        for action in Replay.actions(for: found, in: tight) {
            if case .failure(let rejection) = play.apply(action) { reasons.append(rejection.reason) }
        }
        let expectedReasons: [Reason] = [.budgetExhausted]
        #expect(reasons == expectedReasons)
        #expect(play.outcome != .solved)
        let roomy: Level = try Self.tight(budget: 5)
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
        for action in Replay.actions(for: found, in: marked) { _ = play.apply(action) }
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
        let short: GardenWitness = Self.handWitness(target: F.fxSolution, moves: F.fxWitness)
        let expected: [Action] = [
            .turn(lamp: "r0c0", direction: 1, tick: 1), .turn(lamp: "r0c0", direction: 1, tick: 2),
            .turn(lamp: "r0c0", direction: 1, tick: 3), .turn(lamp: "r0c2", direction: -1, tick: 4),
            .turn(lamp: "r0c2", direction: -1, tick: 5), .commit(tick: 6),
        ]
        #expect(Replay.actions(for: short, in: level) == expected)
        #expect(Replay.verify(level, witness: short))
        if let found = try Self.witness(level) {
            #expect(Replay.actions(for: found, in: level) == expected, "the solver's witness (acceptance scenario)")
        } else {
            Issue.record("fx-small is solvable")
        }
        // Seven turns (r2c0 +1 then −1 added) where five suffice: refused by the count, though the play solves within
        // the budget of 9.
        var around: [DialTurn] = F.fxWitness
        around.append(Self.turn(6, 1))
        around.append(Self.turn(6, -1))
        let long: GardenWitness = Self.handWitness(target: F.fxSolution, moves: around)
        #expect(long.moveCount == 7)
        #expect(!Replay.verify(level, witness: long))
        var play: Play = Play(level: level)
        for action in Replay.actions(for: long, in: level) { _ = play.apply(action) }
        #expect(play.outcome == .solved)
        // No turns: only a commit, of a start that does not solve.
        let none: GardenWitness = Self.handWitness(target: level.startSetting, moves: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: none, in: level) == commitOnly)
        #expect(!Replay.verify(level, witness: none))
        // Targets that are not boards: a hue of 12, a pinned lamp moved (r1c1 off its 1), a lamp missing.
        let offRing: GardenWitness = Self.handWitness(target: GardenSetting(hues: [13, 0, 1, 7, 5]),
                                                      moves: F.fxWitness)
        #expect(!Replay.verify(level, witness: offRing))
        let movedPin: GardenWitness = Self.handWitness(target: GardenSetting(hues: [1, 0, 2, 7, 5]),
                                                       moves: F.fxWitness)
        #expect(!Replay.verify(level, witness: movedPin))
        let missing: GardenWitness = Self.handWitness(target: GardenSetting(hues: [1, 0, 1, 7]), moves: F.fxWitness)
        #expect(!Replay.verify(level, witness: missing))
        // A control outside the garden has no bed id: the empty id, refused by the play as an unknown lamp.
        if let outside = DialTurn(control: 9, direction: 1) {
            let stray: Action = Replay.action(outside, in: level, tick: 1)
            #expect(stray == Action.turn(lamp: "", direction: 1, tick: 1))
            var fresh: Play = Play(level: level)
            let result: Result<Play.Outcome, ActionRejected> = fresh.apply(stray)
            #expect(Self.kind(result) == "unknownLamp")
        }
    }

    // MARK: - Replay digest (T-R03G1302-007, FR-R03G1302-010)

    /// The plan's 20 actions on r03-g13-fx-small (budget 9; lamps r0c0, r0c2, r1c1, r2c0, r2c2 at hues 10, 2, 1, 7,
    /// 5; r1c1 and r2c2 pinned; only hues 1, 0, 1, 7, 5 solve). Comments give the hues and the moves spent; 7 are
    /// refused.
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.undo(tick: 1))                                 // 1: refused: nothingToUndo
        s.append(.turn(lamp: "r0c0", direction: 1, tick: 2))     // 2: 11, 2, 1, 7, 5; 1 move
        s.append(.turn(lamp: "r1c1", direction: 1, tick: 3))     // 3: refused: pinnedLamp
        s.append(.turn(lamp: "r0c1", direction: 1, tick: 4))     // 4: refused: unknownLamp (a flower)
        s.append(.turn(lamp: "r0c2", direction: 2, tick: 5))     // 5: refused: badDirection
        s.append(.turn(lamp: "r0c2", direction: -1, tick: 2))    // 6: refused: staleTick
        s.append(.commit(tick: 6))                               // 7: failedCommit, play open
        s.append(.undo(tick: 7))                                 // 8: the start; 0 moves
        s.append(.redo(tick: 8))                                 // 9: 11, 2, 1, 7, 5; 1
        s.append(.redo(tick: 9))                                 // 10: refused: nothingToRedo
        s.append(.restart(tick: 10))                             // 11: the start; 0
        s.append(.turn(lamp: "r0c0", direction: 1, tick: 11))    // 12: 11, 2, …; 1
        s.append(.turn(lamp: "r0c0", direction: 1, tick: 12))    // 13: 0, 2, …; 2
        s.append(.turn(lamp: "r0c0", direction: 1, tick: 13))    // 14: 1, 2, …; 3
        s.append(.turn(lamp: "r0c2", direction: -1, tick: 14))   // 15: 1, 1, …; 4
        s.append(.turn(lamp: "r0c2", direction: -1, tick: 15))   // 16: 1, 0, 1, 7, 5 (the target); 5
        s.append(.turn(lamp: "r2c0", direction: 1, tick: 16))    // 17: 1, 0, 1, 8, 5; 6
        s.append(.undo(tick: 17))                                // 18: the target; 5
        s.append(.commit(tick: 18))                              // 19: solved
        s.append(.turn(lamp: "r0c0", direction: 1, tick: 19))    // 20: refused: levelEnded
        return s
    }

    /// The plan's expected kind of each action of ``script()``: `accepted`, `failedCommit`, `solved`, or the
    /// refusal reason's raw value.
    static let expectedKinds: [String] = [
        "nothingToUndo", "accepted", "pinnedLamp", "unknownLamp", "badDirection", "staleTick", "failedCommit",
        "accepted", "accepted", "nothingToRedo", "accepted", "accepted", "accepted", "accepted", "accepted",
        "accepted", "accepted", "accepted", "solved", "levelEnded",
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
        let oneUp: GardenSetting = GardenSetting(hues: [11, 2, 1, 7, 5])
        let lampMoved: GardenSetting = GardenSetting(hues: [1, 0, 1, 8, 5])
        for index in 0..<actions.count {
            let result: Result<Play.Outcome, ActionRejected> = play.apply(actions[index])
            kinds.append(Self.kind(result))
            if index == 1 {
                #expect(play.setting == oneUp)
                #expect(play.moves == 1, "1 move after action 2")
            }
            if index == 6 {
                #expect(play.setting == oneUp)
                #expect(play.moves == 1)
                let judged: GardenJudgement = Light.physicalJudge(level, oneUp)
                #expect(judged != .solved)
                #expect(play.outcome == .failedCommit(judged), "the first commit fails, play open")
                #expect(!play.outcome.hasEnded)
            }
            if index == 7 {
                #expect(play.setting == level.startSetting, "undo back to the start")
                #expect(play.moves == 0)
            }
            if index == 8 {
                #expect(play.setting == oneUp, "redo")
                #expect(play.moves == 1)
            }
            if index == 10 {
                #expect(play.setting == level.startSetting, "restart")
                #expect(play.moves == 0, "0 moves after action 11")
            }
            if index == 15 {
                #expect(play.setting == F.fxSolution)
                #expect(play.moves == 5, "5 moves after action 16")
            }
            if index == 16 {
                #expect(play.setting == lampMoved)
                #expect(play.moves == 6, "6 moves after action 17")
            }
            if index == 17 {
                #expect(play.setting == F.fxSolution, "undo back to the witness target")
                #expect(play.moves == 5)
            }
        }
        #expect(kinds == Self.expectedKinds)
        #expect(play.setting == F.fxSolution)
        #expect(play.moves == 5)
        #expect(play.outcome == .solved)
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try F.fxSmall()
        let hash: String = Replay.digest(level, actions: Self.script())
        #expect(hash.count == 64)
        if Self.pinnedDigest == "RECORD" { print("RECORD SpectrumGardenReplayTests replay digest: \(hash)") }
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
        // lines[i] follows action i (1-based). A refused action repeats the line before it (the fingerprint excludes
        // the last tick).
        #expect(lines[1] == lines[0], "refused undo")
        #expect(lines[2] != lines[0], "an accepted turn")
        #expect(lines[3] == lines[2], "refused pinned lamp")
        #expect(lines[4] == lines[2], "refused unknown lamp")
        #expect(lines[5] == lines[2], "refused bad direction")
        #expect(lines[6] == lines[2], "refused stale tick")
        #expect(lines[7] != lines[6], "the failed commit changes the outcome")
        #expect(lines[8] == lines[0], "undo back to the start")
        #expect(lines[9] == lines[2], "redo to one move")
        #expect(lines[10] == lines[9], "refused redo")
        #expect(lines[11] == lines[0], "restart is the start")
        #expect(lines[12] == lines[2], "the same turn after a restart reaches the same state")
        #expect(lines[17] != lines[16], "an extra turn")
        #expect(lines[18] == lines[16], "undo back to the witness target")
        #expect(lines[19] != lines[18], "the solving commit changes the outcome")
        #expect(lines[20] == lines[19], "refused after the end")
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
        // Action 17 with −1: r2c0 turns 7 → 6 instead of 7 → 8.
        var changed: [Action] = actions
        changed[16] = .turn(lamp: "r2c0", direction: -1, tick: 16)
        let changedDigest: String = Replay.digest(level, actions: changed)
        #expect(changedDigest != first)
        var changedPlay: Play = Play(level: level)
        for action in changed { _ = changedPlay.apply(action) }
        #expect(changedPlay.outcome == .solved, "the undo still returns to the target")
    }

    // MARK: - Shared pipeline (T-R03G1302-007, FR-R03G1302-012, SC-R03G1302-007)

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

    @Test func pipelinePartsCarryTurnsCountAndWork() throws {
        var checked: Int = 0
        for level in try Self.smallLevels() {
            guard let found = try Self.witness(level) else { continue }
            let parts: (solution: [DialTurn], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.moves, "\(level.id): solution")
            #expect(parts.shortest == found.moveCount, "\(level.id): shortest")
            #expect(parts.shortest == found.moves.count, "\(level.id): shortest is the turn count")
            #expect(parts.explored == found.work, "\(level.id): explored")
            checked += 1
        }
        #expect(checked >= 5)
    }
}
