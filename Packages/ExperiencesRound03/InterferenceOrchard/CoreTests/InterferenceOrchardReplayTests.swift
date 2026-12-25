// InterferenceOrchardReplayTests — feature R03-G15-02 T-R03G1502-005 and T-R03G1502-007 (agent B) (User Stories 3, 4
// and 5; FR-R03G1502-009, 010, 012; SC-R03G1502-004, 005, 006, 007; research S5, S7;
// contracts/interference-orchard-solver.md). The public checks of Interference Orchard's solver output, the replay
// digest and the shared pipeline:
// - Certificates: every certificate of the small levels (the R03-G15-01 fixtures of at most 2,304 settings, so
//   r03-g15-cx-scorch included, then the solver suite's cx-flag, cx-stop, cx-tight, keeper levels cx-keep and
//   cx-cheap, cx-still and the 20 seeded sf-* levels) is accepted by `verifyCertificate`, which returns the solver
//   suite's brute-force count and the independent model's count (spec §Model predictions, research S7); every
//   certificate lists every one of the 48^k settings (no prefix is refuted before it is full). fx-small, cx-delay,
//   tall, even, cx-flag and cx-tight are unique (1), cx-off has 12, cx-scorch 0 (dead ends {0: 3, 1: 45}). Refused:
//   wrong domain sizes (size: the pairs swapped, one 48 per emitter, an emitter fewer, an emitter more, a ring of 11),
//   a dead end that solves (notViolated, in place of a listed solution under every constraint number, and the root), a
//   removed entry (gap), a repeated entry (overlap), a missing last entry (incomplete) and a listed solution that does
//   not solve (notSolved).
// - Contrast: every reported contrast is listed by `moves(in:)`, accepted by `apply`, does not solve, and its reason
//   equals `physicalJudge` of its setting; where witness turns + 1 ≤ budget and the level is not
//   `certifiedImpossible`, the witness actions, the contrast as one action and a commit give exactly
//   `failedCommit(reason)`. On fx-small the contrast is a0 +1 with "unripe::1:"; on cx-stop p0 +1 with "unripe:0::"
//   (a0 −1 at the target still solves and is skipped, a0 +1 is past the stop); on cx-off a0 +1 with "unripe:1::2".
//   cx-still from its solving start power 2 phase 11 is `trivial` with no contrast: all four turns still solve.
// - Witness checks: `verify` is true for every witness within budget; false for a dropped turn, a target off by one
//   phase step, a witness needing more turns than the budget (cx-tight: 5 > 4) and a `certifiedImpossible` level
//   (cx-flag); false for six turns where four suffice, though the play solves; false for targets that are not boards.
//   `actions(for:in:)` gives the stated list and leaves out a control of no dial.
// - Replay digest: the plan's 20-action list on r03-g15-fx-small has a pinned digest (RECORD rule) and each action's
//   accept or refusal kind, setting and move count equal the plan's table; the digest equals
//   `FingerprintChain.digest` of the fingerprints collected here; one changed action (action 7 with +1) changes it.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness turns (minLength 1, maxLength = turn
//   count, branching 4 per turnable emitter, nodeBudget 1,000,000) gives `valid` with shortest equal to the turn
//   count on every small unique level not flagged impossible, at least 5; `pipelineParts` gives (turns, turn count,
//   work).
//
// Pinning rule (tasks.md): while `pinnedDigest` is "RECORD" the digest test prints the computed digest and records an
// issue (`OrchardFixtures.checkPin`, the line "InterferenceOrchardCoreTests pin replay digest: …"); the lead pins the
// value after two agreeing host runs.
//
// No level is defined here. The counterexample, keeper and seeded levels and the brute force are the solver suite's
// (`OrchardSolverFixtures`, written in parallel by another agent); every use goes through `ReplayLevels` below, the
// one place to reconcile. No brute force and no turn builder of its own: turns come from `OrchardFixtures.dials`.
// OrchardSolverFixtures members used (ASSUMES, to reconcile with the solver test file):
//   - `cxFlag()`, `cxStop()`, `cxTight()`, `cxKeep()`, `cxCheap()`, `cxStill()` (throwing or not) ->
//     InterferenceOrchardLevel
//   - `sfLevels()` (throwing or not) -> [InterferenceOrchardLevel]: r03-g15-sf-01 … 20, found here by id
//   - `brute(_:start:)` (start defaulted, throwing or not) returning a value with `count: Int`, the number of
//     solving settings judged with `physicalJudge` only
// Explicit types, plain loops; no mutating call inside an expectation.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import InterferenceOrchardCore

/// The solver suite's levels and brute force used here; the only place that names `OrchardSolverFixtures`.
private enum ReplayLevels {
    /// r03-g15-cx-flag: cx-delay's data marked `certifiedImpossible`; physically solvable in 5 turns.
    static func flag() throws -> InterferenceOrchardLevel { try OrchardSolverFixtures.cxFlag() }
    /// r03-g15-cx-stop: the contrast skips a stop and a still-solving turn.
    static func stop() throws -> InterferenceOrchardLevel { try OrchardSolverFixtures.cxStop() }
    /// r03-g15-cx-tight: cx-delay's data with budget 4; the 5-turn witness does not fit.
    static func tight() throws -> InterferenceOrchardLevel { try OrchardSolverFixtures.cxTight() }
    /// r03-g15-cx-keep: the keeper's tie order.
    static func keep() throws -> InterferenceOrchardLevel { try OrchardSolverFixtures.cxKeep() }
    /// r03-g15-cx-cheap: least cost before fewest changed entries.
    static func cheap() throws -> InterferenceOrchardLevel { try OrchardSolverFixtures.cxCheap() }
    /// r03-g15-cx-still: 11 of 48 settings solve; from power 2 phase 11 every turn still solves.
    static func still() throws -> InterferenceOrchardLevel { try OrchardSolverFixtures.cxStill() }
    /// The 20 seeded levels r03-g15-sf-01 … 20.
    static func seeded() throws -> [InterferenceOrchardLevel] { try OrchardSolverFixtures.sfLevels() }
    /// The brute-force number of solving settings of `level` (physical judgement only).
    static func bruteCount(_ level: InterferenceOrchardLevel) throws -> Int {
        try OrchardSolverFixtures.brute(level).count
    }
}

@Suite struct InterferenceOrchardReplayTests {
    typealias Level = InterferenceOrchardLevel
    typealias Field = InterferenceOrchardField
    typealias Puzzle = InterferenceOrchardPuzzle
    typealias Play = InterferenceOrchardPlay
    typealias Action = InterferenceOrchardAction
    typealias Reason = ActionRejected.Reason
    typealias Replay = InterferenceOrchardReplay
    typealias Solver = InterferenceOrchardSolver
    typealias F = OrchardFixtures

    /// The pinned digest of ``script()`` on r03-g15-fx-small, pinned by the lead from two agreeing host runs
    /// (`host-core`, `host-core-r2`, 2026-12-25; T-R03G1502-007); the simulators must reproduce it.
    static let pinnedDigest: String = "61bae5a5eb6a226ccd2c63bedda1af9a9c54c5886c79621d337f0b855aa06583"

    /// The most settings a small level may have here (two turnable emitters).
    static let settingLimit: Int = 2_304

    /// The solution counts of the independent model (spec §Model predictions and §Counterexamples, research S7), by
    /// id.
    static let modelCounts: [String: Int] = [
        "r03-g15-fx-small": 1, "r03-g15-cx-scorch": 0, "r03-g15-cx-delay": 1, "r03-g15-cx-off": 12,
        "r03-g15-strip": 2, "r03-g15-duo": 4, "r03-g15-quad": 3, "r03-g15-tall": 1, "r03-g15-even": 1,
        "r03-g15-cx-flag": 1, "r03-g15-cx-stop": 5, "r03-g15-cx-tight": 1, "r03-g15-cx-keep": 3,
        "r03-g15-cx-cheap": 3, "r03-g15-cx-still": 11,
        "r03-g15-sf-01": 3, "r03-g15-sf-02": 2, "r03-g15-sf-03": 356, "r03-g15-sf-04": 112, "r03-g15-sf-05": 4,
        "r03-g15-sf-06": 4, "r03-g15-sf-07": 0, "r03-g15-sf-08": 0, "r03-g15-sf-09": 2, "r03-g15-sf-10": 0,
        "r03-g15-sf-11": 1, "r03-g15-sf-12": 0, "r03-g15-sf-13": 0, "r03-g15-sf-14": 0, "r03-g15-sf-15": 7,
        "r03-g15-sf-16": 0, "r03-g15-sf-17": 1, "r03-g15-sf-18": 1, "r03-g15-sf-19": 1, "r03-g15-sf-20": 1,
    ]

    // MARK: - Levels

    /// The small levels: the R03-G15-01 fixtures of at most ``settingLimit`` settings (all but grove), then the solver
    /// suite's counterexamples, keeper levels, cx-still and seeded levels whose ids are not already listed.
    static func smallLevels() throws -> [Level] {
        var result: [Level] = []
        var seen: Set<String> = []
        for level in try F.fixtures() where level.settingCount <= Self.settingLimit {
            result.append(level)
            seen.insert(level.id)
        }
        var more: [Level] = [try ReplayLevels.flag(), try ReplayLevels.stop(), try ReplayLevels.tight()]
        more.append(try ReplayLevels.keep())
        more.append(try ReplayLevels.cheap())
        more.append(try ReplayLevels.still())
        more.append(contentsOf: try ReplayLevels.seeded())
        for level in more where !seen.contains(level.id) && level.settingCount <= Self.settingLimit {
            result.append(level)
            seen.insert(level.id)
        }
        return result
    }

    // MARK: - Helpers

    /// The dial turn of `control` by `direction` (`OrchardFixtures.dials`); nil for a direction other than ±1.
    static func turn(_ control: Int, _ direction: Int) -> DialTurn? {
        F.dials([control], [direction]).first
    }

    /// The domain sizes of `level`, written out here: 4 and 12 per turnable emitter.
    static func sizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        for _ in level.turnableEmitters {
            result.append(4)
            result.append(12)
        }
        return result
    }

    /// The solver's witness (solved or trivial, else nil) and certificate (of the witness or an unsolvable result).
    static func outcome(_ level: Level) throws -> (witness: OrchardWitness?, certificate: ProductRefutation?) {
        let result: OrchardSolverResult = try Solver.solve(level)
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
    static func witness(_ level: Level) throws -> OrchardWitness? {
        try outcome(level).witness
    }

    /// The solver's certificate of `level`, or nil.
    static func certificate(_ level: Level) throws -> ProductRefutation? {
        try outcome(level).certificate
    }

    /// `witness` with its target and moves replaced, every other field kept.
    static func rebuilt(_ witness: OrchardWitness, target: OrchardSetting, moves: [DialTurn]) -> OrchardWitness {
        OrchardWitness(target: target, moves: moves, changedEntries: witness.changedEntries,
                       solutionCount: witness.solutionCount, work: witness.work, contrast: witness.contrast,
                       certificate: witness.certificate, contradictsFlag: witness.contradictsFlag)
    }

    /// A hand-made witness of `moves` to `target` (no contrast, no certificate).
    static func handWitness(target: OrchardSetting, moves: [DialTurn]) -> OrchardWitness {
        OrchardWitness(target: target, moves: moves, changedEntries: 0, solutionCount: 1, work: 1, contrast: nil,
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

    /// The number of dead ends of `certificate` under each constraint 0, 1, 2 (others not counted).
    static func deadEndSplit(_ certificate: ProductRefutation) -> [Int] {
        var result: [Int] = [0, 0, 0]
        for entry in certificate.entries {
            if case .deadEnd(_, let constraint) = entry, constraint >= 0, constraint < 3 { result[constraint] += 1 }
        }
        return result
    }

    /// The witness actions without their commit, then `extra` as one turn on tick n + 1 and a commit on n + 2, played
    /// on a fresh play of `level`; returns the play and the number of refused actions.
    static func playWithContrast(_ level: Level, _ found: OrchardWitness,
                                 _ extra: DialTurn) -> (play: Play, refused: Int, named: Bool) {
        var actions: [Action] = Replay.actions(for: found, in: level)
        actions.removeLast()
        let n: Int = found.moves.count
        var named: Bool = false
        if let turn = Replay.action(extra, in: level, tick: n + 1) {
            actions.append(turn)
            named = true
        }
        actions.append(.commit(tick: n + 2))
        var play: Play = Play(level: level)
        var refused: Int = 0
        for action in actions {
            if case .failure = play.apply(action) { refused += 1 }
        }
        return (play: play, refused: refused, named: named)
    }

    // MARK: - Certificates (T-R03G1502-005, SC-R03G1502-004)

    @Test func certificatesProveTheBruteForceAndModelCounts() throws {
        var checked: Int = 0
        var unique: Int = 0
        var multiple: Int = 0
        var none: Int = 0
        for level in try Self.smallLevels() {
            let found: (witness: OrchardWitness?, certificate: ProductRefutation?) = try Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            let brute: Int = try ReplayLevels.bruteCount(level)
            #expect(proven == brute, "\(level.id): the brute-force count")
            #expect(certificate.solutions.count == proven, "\(level.id): listed solutions")
            #expect(certificate.entries.count == level.settingCount, "\(level.id): every full setting listed")
            #expect(certificate.domainSizes == Self.sizes(level), "\(level.id): domain sizes")
            #expect(Replay.domainSizes(level) == Self.sizes(level), "\(level.id): replay domain sizes")
            if let expected = Self.modelCounts[level.id] {
                #expect(proven == expected, "\(level.id): the model's count")
            } else {
                Issue.record("\(level.id): no model count")
            }
            if let witness = found.witness {
                #expect(witness.solutionCount == proven, "\(level.id): solution count")
                #expect(witness.isUnique == (proven == 1), "\(level.id): uniqueness")
            } else {
                #expect(proven == 0, "\(level.id): no witness only when nothing solves")
            }
            if proven == 0 { none += 1 }
            if proven == 1 { unique += 1 }
            if proven >= 2 { multiple += 1 }
            checked += 1
        }
        // Nine R03-G15-01 fixtures, six solver-suite levels and 20 seeded levels.
        #expect(checked == 35)
        #expect(unique == 11)
        #expect(multiple == 16)
        #expect(none == 8)
    }

    @Test func namedLevelsAreProven() throws {
        let cases: [(Level, Int)] = [
            (try F.fxSmall(), 1), (try F.cxScorch(), 0), (try F.cxDelay(), 1), (try F.cxOff(), 12),
            (try F.strip(), 2), (try F.duo(), 4), (try F.quad(), 3), (try F.tall(), 1), (try F.even(), 1),
            (try ReplayLevels.flag(), 1), (try ReplayLevels.stop(), 5), (try ReplayLevels.tight(), 1),
            (try ReplayLevels.keep(), 3), (try ReplayLevels.cheap(), 3), (try ReplayLevels.still(), 11),
        ]
        for (level, count) in cases {
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == count, "\(level.id)")
        }
        // fx-small: entries (power 0, phase 0, power 1, phase 1); the solution powers 2, 2, phases 3, 6.
        let small: ProductRefutation? = try Self.certificate(try F.fxSmall())
        let smallExpected: [[Int]] = [[2, 3, 2, 6]]
        #expect(small?.solutions == smallExpected)
        let smallSizes: [Int] = [4, 12, 4, 12]
        #expect(small?.domainSizes == smallSizes)
        // cx-off: the 12 settings with emitter 0 at power 0, every phase.
        if let off = try Self.certificate(try F.cxOff()) {
            #expect(off.solutions.count == 12)
            for listed in off.solutions {
                #expect(listed.count == 2 && listed[0] == 0, "cx-off: \(listed) has emitter 0 off")
            }
        } else {
            Issue.record("cx-off: no certificate")
        }
        // The honest impossible fixture is unsolvable, never a witness, with the model's dead-end split.
        let scorch: Level = try F.cxScorch()
        let result: OrchardSolverResult = try Solver.solve(scorch)
        if case .unsolvable(let work, let certificate?) = result {
            #expect(work == 53, "cx-scorch: work")
            #expect(certificate.entries.count == 48, "cx-scorch: entries")
            #expect(certificate.solutions.isEmpty, "cx-scorch: no listed solution")
            let split: [Int] = [3, 45, 0]
            #expect(Self.deadEndSplit(certificate) == split, "cx-scorch: dead ends by constraint")
            let provenScorch: Int = try Replay.verifyCertificate(scorch, certificate)
            #expect(provenScorch == 0, "cx-scorch: proven unsolvable")
        } else {
            Issue.record("cx-scorch must be unsolvable with a certificate, got \(result)")
        }
        #expect(scorch.certifiedImpossible, "cx-scorch carries the flag")
    }

    @Test func wrongDomainSizesAreRefused() throws {
        let small: Level = try F.fxSmall()
        guard let certificate = try Self.certificate(small) else {
            Issue.record("no certificate")
            return
        }
        // The pairs swapped (12, 4), the field's 48 per emitter, an emitter fewer, an emitter more, a ring of 11.
        let wrong: [[Int]] = [[12, 4, 12, 4], [48, 48], [4, 12], [4, 12, 4, 12, 4, 12], [4, 11, 4, 12]]
        for sizes in wrong {
            let changed: ProductRefutation = ProductRefutation(domainSizes: sizes, entries: certificate.entries)
            let error: RefutationError? = Self.refusal(small, changed)
            if case .size = error {} else {
                Issue.record("\(sizes): expected a size refusal, got \(String(describing: error))")
            }
            #expect(error?.reasonCode == "vc.refutation.size", "\(sizes)")
        }
        // Another level's certificate (cx-scorch: sizes 4, 12).
        if let other = try Self.certificate(try F.cxScorch()) {
            if case .size = Self.refusal(small, other) {} else { Issue.record("expected a size refusal (cx-scorch)") }
        }
    }

    @Test func deadEndThatSolvesIsRefused() throws {
        var tampered: Int = 0
        for level in [try F.fxSmall(), try F.strip(), try F.cxOff()] {
            guard let certificate = try Self.certificate(level), let listed = Self.firstSolution(certificate) else {
                Issue.record("\(level.id): no certificate with a listed solution")
                continue
            }
            for constraint in -1...3 {
                var entries: [RefutationEntry] = certificate.entries
                entries[listed.index] = .deadEnd(prefix: listed.setting, constraint: constraint)
                let changed: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes,
                                                                   entries: entries)
                let error: RefutationError? = Self.refusal(level, changed)
                #expect(error == RefutationError.notViolated(entry: listed.index),
                        "\(level.id): constraint \(constraint)")
                #expect(error?.reasonCode == "vc.refutation.notViolated")
                tampered += 1
            }
            // The root (empty prefix) covers every setting but is never refuted: a short prefix decides no spot.
            for constraint in 0..<3 {
                let root: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes, entries: [
                    .deadEnd(prefix: [], constraint: constraint)])
                #expect(Self.refusal(level, root) == RefutationError.notViolated(entry: 0),
                        "\(level.id): root, constraint \(constraint)")
            }
        }
        // Constraints −1 … 3 on three levels.
        #expect(tampered == 15)
    }

    @Test func gapOverlapAndIncompleteAreRefused() throws {
        var checked: Int = 0
        for level in [try F.fxSmall(), try F.cxScorch(), try F.cxOff()] {
            guard let certificate = try Self.certificate(level), certificate.entries.count >= 3 else {
                Issue.record("\(level.id): a certificate of at least 3 entries")
                continue
            }
            let sizes: [Int] = certificate.domainSizes
            var dropped: [RefutationEntry] = certificate.entries
            dropped.remove(at: 1)
            let gap: RefutationError? = Self.refusal(level, ProductRefutation(domainSizes: sizes, entries: dropped))
            #expect(gap == RefutationError.gap(entry: 1), "\(level.id): gap")
            #expect(gap?.reasonCode == "vc.refutation.gap")
            var repeated: [RefutationEntry] = certificate.entries
            repeated.insert(repeated[1], at: 2)
            let overlap: RefutationError? = Self.refusal(level,
                                                         ProductRefutation(domainSizes: sizes, entries: repeated))
            #expect(overlap == RefutationError.overlap(entry: 2), "\(level.id): overlap")
            var short: [RefutationEntry] = certificate.entries
            short.removeLast()
            let incomplete: RefutationError? = Self.refusal(level,
                                                            ProductRefutation(domainSizes: sizes, entries: short))
            #expect(incomplete == RefutationError.incomplete, "\(level.id): incomplete")
            checked += 1
        }
        #expect(checked == 3)
    }

    @Test func listedSolutionThatDoesNotSolveIsRefused() throws {
        // The first dead end (always a full setting) listed as a solution instead: it does not solve.
        var checked: Int = 0
        for level in [try F.fxSmall(), try F.cxScorch(), try F.cxOff()] {
            guard let certificate = try Self.certificate(level), let dead = Self.firstDeadEnd(certificate) else {
                Issue.record("\(level.id): a certificate with a dead end")
                continue
            }
            #expect(dead.prefix.count == certificate.domainSizes.count, "\(level.id): a full dead end")
            var entries: [RefutationEntry] = certificate.entries
            entries[dead.index] = .solution(dead.prefix)
            let error: RefutationError? = Self.refusal(
                level, ProductRefutation(domainSizes: certificate.domainSizes, entries: entries))
            #expect(error == RefutationError.notSolved(entry: dead.index), "\(level.id)")
            #expect(error?.reasonCode == "vc.refutation.notSolved")
            checked += 1
        }
        #expect(checked == 3)
    }

    // MARK: - Contrast (T-R03G1502-005, SC-R03G1502-005)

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
                    #expect(Field.physicalJudge(level, next) == .solved, "\(level.id): \(move) still solves")
                }
                continue
            }
            let listed: [DialTurn] = puzzle.moves(in: found.target)
            #expect(listed.contains(contrast.move), "\(level.id): the contrast is a listed turn")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is accepted by apply")
                continue
            }
            let judged: OrchardJudgement = Field.physicalJudge(level, moved)
            #expect(judged != .solved, "\(level.id): the contrast does not solve")
            #expect(judged == contrast.reason, "\(level.id): reason of the physical judgement")
            contrasts += 1
            let played: (play: Play, refused: Int, named: Bool) = Self.playWithContrast(level, found, contrast.move)
            #expect(played.named, "\(level.id): the contrast has a dial id")
            if found.moveCount + 1 <= level.budget && !level.certifiedImpossible {
                #expect(played.refused == 0, "\(level.id): every action accepted")
                #expect(played.play.outcome == .failedCommit(contrast.reason), "\(level.id): failed commit")
                failed += 1
            } else if level.certifiedImpossible {
                #expect(played.play.outcome == .impossible, "\(level.id): a flagged level commits impossible")
            } else {
                // The witness spends the budget, so the play refuses a turn (budgetExhausted).
                #expect(played.refused >= 1, "\(level.id): the turn past the budget is refused")
            }
        }
        #expect(contrasts >= 15)
        #expect(failed >= 10)
    }

    @Test func smallFixtureContrastIsPowerUp() throws {
        let level: Level = try F.fxSmall()
        guard let found = try Self.witness(level), let contrast = found.contrast else {
            Issue.record("fx-small has a witness with a contrast")
            return
        }
        #expect(found.target == F.fxSolution)
        #expect(found.moves == F.fxWitness)
        #expect(contrast.move == Self.turn(0, 1), "a0 +1")
        let reason: OrchardJudgement = .unripe(scorched: [], unlit: [1], woken: [])
        #expect(contrast.reason == reason)
        #expect(contrast.reason.canonicalText == "unripe::1:")
        var actions: [Action] = Replay.actions(for: found, in: level)
        actions.removeLast()
        actions.append(.turn(dial: "a0", direction: 1, tick: 5))
        actions.append(.commit(tick: 6))
        var play: Play = Play(level: level)
        for action in actions { _ = play.apply(action) }
        #expect(play.outcome == .failedCommit(reason))
        #expect(play.outcome.canonicalText == "failedCommit:unripe::1:")
        #expect(play.moves == 5)
    }

    @Test func stopAndOffContrasts() throws {
        // cx-stop: target power 3 phase 7 after p0 +1 three times; a0 +1 is past the stop, a0 −1 still solves, so the
        // contrast is p0 +1 (the spot scorches).
        let stop: Level = try ReplayLevels.stop()
        if let found = try Self.witness(stop), let contrast = found.contrast {
            let target: OrchardSetting = OrchardSetting(powers: [3], phases: [7])
            let scorched: OrchardJudgement = .unripe(scorched: [0], unlit: [], woken: [])
            #expect(found.target == target, "cx-stop target")
            #expect(found.moves == F.dials([1, 1, 1], [1, 1, 1]), "cx-stop p0 +1 three times")
            #expect(contrast.move == Self.turn(1, 1), "cx-stop p0 +1")
            #expect(contrast.reason == scorched)
            #expect(contrast.reason.canonicalText == "unripe:0::")
            if let down = Self.turn(0, -1), let skipped = Puzzle(level: stop).apply(down, to: found.target) {
                #expect(Field.physicalJudge(stop, skipped) == .solved, "a0 −1 still solves")
            } else {
                Issue.record("cx-stop: a0 −1 applies at the target")
            }
            if let up = Self.turn(0, 1) {
                #expect(!Puzzle(level: stop).moves(in: found.target).contains(up), "a0 +1 is past the stop")
            }
            var actions: [Action] = Replay.actions(for: found, in: stop)
            actions.removeLast()
            actions.append(.turn(dial: "p0", direction: 1, tick: 4))
            actions.append(.commit(tick: 5))
            var play: Play = Play(level: stop)
            for action in actions { _ = play.apply(action) }
            #expect(play.outcome == .failedCommit(scorched), "cx-stop failed commit")
        } else {
            Issue.record("cx-stop has a witness with a contrast")
        }
        // cx-off: target power 0 phase 8 after a0 −1 three times; every phase turn still solves, so a0 +1.
        let off: Level = try F.cxOff()
        if let found = try Self.witness(off), let contrast = found.contrast {
            let reason: OrchardJudgement = .unripe(scorched: [1], unlit: [], woken: [2])
            #expect(found.target == F.cxOffNearest, "cx-off target")
            #expect(found.moves == F.dials([0, 0, 0], [-1, -1, -1]), "cx-off a0 −1 three times")
            #expect(found.solutionCount == 12)
            #expect(!found.isUnique)
            #expect(contrast.move == Self.turn(0, 1), "cx-off a0 +1")
            #expect(contrast.reason == reason)
            #expect(contrast.reason.canonicalText == "unripe:1::2")
            var actions: [Action] = Replay.actions(for: found, in: off)
            actions.removeLast()
            actions.append(.turn(dial: "a0", direction: 1, tick: 4))
            actions.append(.commit(tick: 5))
            var play: Play = Play(level: off)
            for action in actions { _ = play.apply(action) }
            #expect(play.outcome == .failedCommit(reason), "cx-off failed commit")
        } else {
            Issue.record("cx-off has a witness with a contrast")
        }
    }

    @Test func stillLevelFromItsSolvingStartHasNoContrast() throws {
        let still: Level = try ReplayLevels.still()
        // From its own start (power 0 phase 11): a0 +1 solves; the contrast a0 −1 goes back to the dark start.
        if let found = try Self.witness(still), let contrast = found.contrast {
            #expect(found.moves == F.dials([0], [1]), "cx-still a0 +1")
            #expect(contrast.move == Self.turn(0, -1), "cx-still a0 −1")
            #expect(contrast.reason.canonicalText == "unripe::0:")
        } else {
            Issue.record("cx-still has a witness with a contrast from its start")
        }
        let start: OrchardSetting = OrchardSetting(powers: [2], phases: [11])
        let result: OrchardSolverResult = try Solver.solve(still, start: start)
        guard case .trivial(let found) = result else {
            Issue.record("cx-still from power 2 phase 11 is trivial, got \(result)")
            return
        }
        #expect(found.moves.isEmpty)
        #expect(found.contrast == nil)
        #expect(found.target == start)
        let puzzle: Puzzle = Puzzle(level: still)
        let turns: [DialTurn] = puzzle.moves(in: start)
        #expect(turns.count == 4, "a0 ±1 and p0 ±1")
        for move in turns {
            guard let next = puzzle.apply(move, to: start) else {
                Issue.record("\(move) applies")
                continue
            }
            #expect(Field.physicalJudge(still, next) == .solved, "\(move) still solves")
        }
    }

    // MARK: - Witness checks (T-R03G1502-005, FR-R03G1502-009)

    @Test func everyWitnessWithinBudgetVerifies() throws {
        var verified: Int = 0
        for level in try Self.smallLevels() {
            guard let found = try Self.witness(level) else { continue }
            let expected: Bool = found.moveCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            let reached: OrchardSetting? = PuzzleReplay.replayed(Puzzle(level: level), moves: found.moves,
                                                                 from: level.startSetting)
            #expect(reached == found.target, "\(level.id): the turns reach the target")
            #expect(Puzzle(level: level).isBoard(found.target), "\(level.id): the target is a board")
            #expect(Replay.turnCount(from: level.startSetting, to: found.target) == found.moveCount,
                    "\(level.id): the line plus ring distance sum")
        }
        // 27 solved levels: all but cx-flag (flagged) and cx-tight (5 > 4) fit their budgets.
        #expect(verified == 25)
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
            guard let emitter = level.turnableEmitters.first else { continue }
            var target: OrchardSetting = found.target
            target.phases[emitter] = (target.phases[emitter] + 1) % 12
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: target, moves: found.moves)),
                    "\(level.id): target off by one phase step")
            tampered += 1
        }
        #expect(tampered >= 15)
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() throws {
        // cx-tight: cx-delay's data with budget 4; the witness needs 5 turns (p0 −1 five times).
        let tight: Level = try ReplayLevels.tight()
        guard let found = try Self.witness(tight) else {
            Issue.record("cx-tight is solvable")
            return
        }
        #expect(tight.budget == 4)
        #expect(found.moveCount == 5)
        #expect(found.moves == F.dials([1, 1, 1, 1, 1], [-1, -1, -1, -1, -1]), "p0 −1 five times")
        #expect(found.target == F.cxDelaySolution)
        #expect(!Replay.verify(tight, witness: found), "over budget")
        let reached: OrchardSetting? = PuzzleReplay.replayed(Puzzle(level: tight), moves: found.moves,
                                                             from: tight.startSetting)
        #expect(reached == found.target, "the puzzle check still holds")
        var play: Play = Play(level: tight)
        var reasons: [Reason] = []
        for action in Replay.actions(for: found, in: tight) {
            if case .failure(let rejection) = play.apply(action) { reasons.append(rejection.reason) }
        }
        let expectedReasons: [Reason] = [.budgetExhausted]
        #expect(reasons == expectedReasons, "refusals")
        #expect(play.moves == 4)
        #expect(play.outcome != .solved, "not solved")
        // The same witness on cx-delay (budget 6) verifies.
        let delay: Level = try F.cxDelay()
        #expect(Replay.verify(delay, witness: found), "cx-delay fits the same witness")
    }

    @Test func impossibleMarkedLevelDoesNotVerify() throws {
        let delay: Level = try F.cxDelay()
        guard let plain = try Self.witness(delay) else {
            Issue.record("cx-delay is solvable")
            return
        }
        #expect(Replay.verify(delay, witness: plain))
        let flagged: Level = try ReplayLevels.flag()
        guard let found = try Self.witness(flagged) else {
            Issue.record("cx-flag is physically solvable")
            return
        }
        #expect(found.contradictsFlag)
        #expect(found.moves == F.dials([1, 1, 1, 1, 1], [-1, -1, -1, -1, -1]), "p0 −1 five times")
        #expect(found.moveCount <= flagged.budget)
        #expect(!Replay.verify(flagged, witness: found))
        var play: Play = Play(level: flagged)
        for action in Replay.actions(for: found, in: flagged) { _ = play.apply(action) }
        #expect(play.outcome == .impossible)
        #expect(play.setting == found.target)
    }

    @Test func actionListIsAsStated() throws {
        let level: Level = try F.fxSmall()
        let short: OrchardWitness = Self.handWitness(target: F.fxSolution, moves: F.fxWitness)
        let expected: [Action] = [
            .turn(dial: "a0", direction: 1, tick: 1), .turn(dial: "a1", direction: -1, tick: 2),
            .turn(dial: "p1", direction: 1, tick: 3), .turn(dial: "p1", direction: 1, tick: 4), .commit(tick: 5),
        ]
        #expect(Replay.actions(for: short, in: level) == expected)
        #expect(Replay.verify(level, witness: short))
        if let found = try Self.witness(level) {
            #expect(Replay.actions(for: found, in: level) == expected, "the solver's witness (acceptance scenario)")
        } else {
            Issue.record("fx-small is solvable")
        }
        // Six turns (p0 +1 then −1 added) where four suffice: refused by the count, though the play solves within
        // the budget of 8.
        var around: [DialTurn] = F.fxWitness
        around.append(contentsOf: F.dials([1, 1], [1, -1]))
        let long: OrchardWitness = Self.handWitness(target: F.fxSolution, moves: around)
        #expect(long.moveCount == 6)
        #expect(!Replay.verify(level, witness: long))
        var play: Play = Play(level: level)
        for action in Replay.actions(for: long, in: level) { _ = play.apply(action) }
        #expect(play.outcome == .solved)
        // No turns: only a commit, of a start that does not solve.
        let none: OrchardWitness = Self.handWitness(target: level.startSetting, moves: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: none, in: level) == commitOnly)
        #expect(!Replay.verify(level, witness: none))
        // Targets that are not boards: a phase of 12, a power of 4, the pinned emitter 2 moved, an emitter missing.
        let offRing: OrchardSetting = OrchardSetting(powers: [2, 2, 2], phases: [3, 12, 8])
        let offStop: OrchardSetting = OrchardSetting(powers: [4, 2, 2], phases: [3, 6, 8])
        let movedPin: OrchardSetting = OrchardSetting(powers: [2, 2, 3], phases: [3, 6, 8])
        let missing: OrchardSetting = OrchardSetting(powers: [2, 2], phases: [3, 6])
        for target in [offRing, offStop, movedPin, missing] {
            #expect(!Replay.verify(level, witness: Self.handWitness(target: target, moves: F.fxWitness)),
                    "\(target.line) is not a board")
        }
        // A control past the last emitter has no dial id: left out of the actions, its tick unused.
        if let outside = Self.turn(6, 1) {
            #expect(Replay.action(outside, in: level, tick: 1) == nil)
            let stray: OrchardWitness = Self.handWitness(target: level.startSetting, moves: [outside])
            let strayExpected: [Action] = [.commit(tick: 2)]
            #expect(Replay.actions(for: stray, in: level) == strayExpected)
            #expect(!Replay.verify(level, witness: stray))
        } else {
            Issue.record("control 6 +1 is a dial turn")
        }
    }

    // MARK: - Replay digest (T-R03G1502-007, FR-R03G1502-010)

    /// The plan's 20 actions on r03-g15-fx-small (budget 8; powers 1, 3, 2, phases 3, 4, 8; emitter 2 pinned; only
    /// powers 2, 2, 2 with phases 3, 6, 8 solve). Comments give the refusal or the setting and moves after.
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.undo(tick: 0))                                  // 1: refused: nothingToUndo
        s.append(.redo(tick: 0))                                  // 2: refused: nothingToRedo
        s.append(.turn(dial: "a1", direction: 1, tick: 1))        // 3: refused: powerStop (3 is the top)
        s.append(.turn(dial: "a2", direction: 1, tick: 1))        // 4: refused: pinnedEmitter
        s.append(.turn(dial: "p3", direction: 1, tick: 1))        // 5: refused: unknownDial (no emitter 3)
        s.append(.turn(dial: "p0", direction: 2, tick: 1))        // 6: refused: badDirection
        s.append(.turn(dial: "p0", direction: -1, tick: 1))       // 7: a 1 3 2, p 2 4 8; 1 move
        s.append(.turn(dial: "a0", direction: 1, tick: 1))        // 8: refused: staleTick
        s.append(.commit(tick: 2))                                // 9: failedCommit unripe:0:1:, play open
        s.append(.turn(dial: "p0", direction: 1, tick: 3))        // 10: p 3 4 8; 2
        s.append(.turn(dial: "a0", direction: 1, tick: 4))        // 11: a 2 3 2; 3
        s.append(.turn(dial: "a1", direction: -1, tick: 5))       // 12: a 2 2 2; 4
        s.append(.turn(dial: "p1", direction: 1, tick: 6))        // 13: p 3 5 8; 5
        s.append(.turn(dial: "p1", direction: 1, tick: 7))        // 14: p 3 6 8; 6
        s.append(.turn(dial: "p1", direction: 1, tick: 8))        // 15: p 3 7 8; 7
        s.append(.turn(dial: "p1", direction: -1, tick: 9))       // 16: p 3 6 8 (the solution); 8
        s.append(.turn(dial: "a01", direction: 1, tick: 10))      // 17: refused: unknownDial (leading zero)
        s.append(.turn(dial: "p0", direction: 1, tick: 10))       // 18: refused: budgetExhausted
        s.append(.commit(tick: 11))                               // 19: solved
        s.append(.undo(tick: 12))                                 // 20: refused: levelEnded
        return s
    }

    /// The plan's expected kind of each action of ``script()``: `accepted`, `failedCommit`, `solved`, or the
    /// refusal reason's raw value.
    static let expectedKinds: [String] = [
        "nothingToUndo", "nothingToRedo", "powerStop", "pinnedEmitter", "unknownDial", "badDirection", "accepted",
        "staleTick", "failedCommit", "accepted", "accepted", "accepted", "accepted", "accepted", "accepted",
        "accepted", "unknownDial", "budgetExhausted", "solved", "levelEnded",
    ]

    /// After each action of ``script()`` (the plan's table): emitter 0's power (emitter 2 stays power 2 phase 8).
    static let expectedPower0: [Int] = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2]
    /// After each action: emitter 1's power.
    static let expectedPower1: [Int] = [3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 2, 2, 2, 2, 2, 2, 2, 2, 2]
    /// After each action: emitter 0's phase.
    static let expectedPhase0: [Int] = [3, 3, 3, 3, 3, 3, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3]
    /// After each action: emitter 1's phase.
    static let expectedPhase1: [Int] = [4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 5, 6, 7, 6, 6, 6, 6, 6]
    /// After each action: the moves spent.
    static let expectedMoves: [Int] = [0, 0, 0, 0, 0, 0, 1, 1, 1, 2, 3, 4, 5, 6, 7, 8, 8, 8, 8, 8]
    /// The actions of ``script()`` (1-based) that are refused, so their fingerprint repeats the one before.
    static let refusedActions: Set<Int> = [1, 2, 3, 4, 5, 6, 8, 17, 18, 20]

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
        for index in 0..<actions.count {
            let result: Result<Play.Outcome, ActionRejected> = play.apply(actions[index])
            kinds.append(Self.kind(result))
            let expected: OrchardSetting = OrchardSetting(
                powers: [Self.expectedPower0[index], Self.expectedPower1[index], 2],
                phases: [Self.expectedPhase0[index], Self.expectedPhase1[index], 8])
            #expect(play.setting == expected, "setting after action \(index + 1)")
            #expect(play.moves == Self.expectedMoves[index], "moves after action \(index + 1)")
            if index == 8 {
                let judged: OrchardJudgement = .unripe(scorched: [0], unlit: [1], woken: [])
                #expect(Field.physicalJudge(level, play.setting) == judged)
                #expect(play.outcome == .failedCommit(judged), "the first commit fails, play open")
                #expect(play.outcome.canonicalText == "failedCommit:unripe:0:1:")
                #expect(!play.outcome.hasEnded)
            }
            if index == 15 {
                #expect(play.setting == F.fxSolution, "the solving setting after action 16")
                #expect(play.moves == level.budget, "every move spent")
            }
        }
        #expect(kinds == Self.expectedKinds)
        // All nine refusal reasons of the play appear.
        var reasons: Set<String> = []
        for reason in Reason.allCases { reasons.insert(reason.rawValue) }
        #expect(reasons.count == 9)
        #expect(reasons.isSubset(of: Set(kinds)))
        #expect(play.setting == F.fxSolution)
        #expect(play.moves == 8)
        #expect(play.outcome == .solved)
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try F.fxSmall()
        let hash: String = Replay.digest(level, actions: Self.script())
        #expect(hash.count == 64)
        if Self.pinnedDigest == "RECORD" { print("RECORD InterferenceOrchardReplayTests replay digest: \(hash)") }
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
        // lines[k] follows action k (1-based). A refused action repeats the line before it (the fingerprint excludes
        // the last tick); every accepted action here changes the setting, the moves or the outcome.
        for k in 1...20 {
            if Self.refusedActions.contains(k) {
                #expect(lines[k] == lines[k - 1], "action \(k) refused")
            } else {
                #expect(lines[k] != lines[k - 1], "action \(k) accepted")
            }
        }
        #expect(lines[16] != lines[14], "same setting, more moves spent")
        #expect(lines[10] != lines[0], "the start setting, two moves spent")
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
        // Action 7 with +1: p0 turns 3 → 4 instead of 3 → 2, so the final setting no longer solves.
        var changed: [Action] = actions
        changed[6] = .turn(dial: "p0", direction: 1, tick: 1)
        let changedDigest: String = Replay.digest(level, actions: changed)
        #expect(changedDigest != first)
        var changedPlay: Play = Play(level: level)
        for action in changed { _ = changedPlay.apply(action) }
        #expect(changedPlay.outcome != .solved, "phase 5 on emitter 0 does not solve")
    }

    // MARK: - Shared pipeline (T-R03G1502-007, FR-R03G1502-012, SC-R03G1502-007)

    @Test func certifyAgreesWithWitnesses() throws {
        var certified: Int = 0
        var uniqueLevels: Int = 0
        for level in try Self.smallLevels() {
            guard !level.certifiedImpossible, let found = try Self.witness(level), found.isUnique,
                  found.moveCount >= 1 else { continue }
            uniqueLevels += 1
            let rules: Puzzle = Puzzle(level: level)
            let branching: Int = max(1, 4 * level.turnableEmitters.count)
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: found.moveCount,
                                                            maxBranching: branching, nodeBudget: 1_000_000)
            let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                rulesID: rules.rulesID, start: level.startSetting, solution: found.moves, budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(stored, rules: rules)
            #expect(certificate.verdict == .valid, "\(level.id): verdict")
            #expect(certificate.shortest == found.moveCount, "\(level.id): shortest")
            if certificate.verdict == .valid && certificate.shortest == found.moveCount { certified += 1 }
        }
        // fx-small, cx-delay, tall, even, cx-tight, sf-11, sf-17, sf-18, sf-19 and sf-20 (cx-flag is flagged).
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
        #expect(checked >= 15)
        // fx-small: 4 turns, work 2,549 (spec §Model predictions).
        if let small = try Self.witness(try F.fxSmall()) {
            let parts: (solution: [DialTurn], shortest: Int, explored: Int) = Replay.pipelineParts(small)
            #expect(parts.solution == F.fxWitness)
            #expect(parts.shortest == 4)
            #expect(parts.explored == 2_549)
        }
    }
}
