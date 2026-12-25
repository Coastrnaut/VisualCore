// SurfaceSonataReplayTests — feature R03-G14-02 T-R03G1402-005 and T-R03G1402-007 (agent B) (User Stories 3, 4 and
// 5; FR-R03G1402-009, 010, 012; SC-R03G1402-004, 005, 006, 007; research S5; contracts/surface-sonata-solver.md).
// The public checks of Surface Sonata's solver output, the replay digest and the shared pipeline:
// - Certificates: every certificate of the small levels (the R03-G14-01 fixtures of at most 2,304 settings, so
//   r03-g14-cx-teeter and cx-clash included, then the solver suite's counterexamples cx-line, cx-flag, cx-stop, its
//   keeper levels cx-keep and cx-cheap, cx-still and the 20 seeded sf-* levels) is accepted by `verifyCertificate`,
//   which returns the solver's solution count and the independent model's count (predictions.md, research S7; no
//   brute force here); every certificate lists every one of the 48^k settings (no prefix is refuted before it is
//   full). fx-small, cx-steep, duo and beads4 are unique (1), solo, wrap and cx-line have 2, wide 3, cx-keep 4, cx-stop
//   8, cx-cheap 24, cx-teeter and cx-clash 0 (dead ends {0: 6, 1: 42} and {1: 43, 2: 5}). Refused: wrong domain sizes
//   (size: the pairs swapped, one 48 per patch, a patch fewer, a patch more, a ring of 11), a dead end that solves
//   (notViolated, in place of a listed solution under every constraint number, and the root), a removed entry (gap),
//   a repeated entry (overlap), a missing last entry (incomplete) and a listed solution that does not solve
//   (notSolved).
// - Contrast: every reported contrast is listed by `moves(in:)`, accepted by `apply`, does not solve, and its reason
//   equals `physicalJudge` of its setting; where witness turns + 1 ≤ budget and the level is not
//   `certifiedImpossible`, the witness actions, the contrast as one action and a commit give exactly
//   `failedCommit(reason)`. On fx-small the contrast is f0 −1 with unsettled(teetering: [], outside: [0, 1],
//   colliding: [1, 2]) ("unsettled::0,1:1,2"); on cx-stop p0 +1 with "unsettled::0:" (f0 −1 at the target still
//   solves and is skipped); on cx-line f0 +1 with "unsettled::0:". cx-still from its solving start frequency 3 phase 4
//   is `trivial` with no contrast: all four turns still solve.
// - Witness checks: `verify` is true for every witness within budget; false for a dropped turn, a target off by one
//   phase step, a witness needing more turns than the budget (sf-11: 7 > 6, sf-20: 8 > 7) and a `certifiedImpossible`
//   level (cx-flag); false for six turns where four suffice, though the play solves; false for targets that are not
//   boards. `actions(for:in:)` gives the stated list and leaves out a control of no dial.
// - Replay digest: the plan's 20-action list on r03-g14-fx-small has a pinned digest (RECORD rule) and each action's
//   accept or refusal kind, setting and move count equal the plan's table; the digest equals
//   `FingerprintChain.digest` of the fingerprints collected here; one changed action (action 7 with +1) changes it.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness turns (uniqueness `.none`, minLength 1,
//   maxLength = turn count, branching 4 per turnable patch, nodeBudget 1,000,000) gives `valid` with shortest equal to
//   the turn count on every small unique level not flagged impossible, at least 5; `pipelineParts` gives (turns, turn
//   count, work).
//
// Pinning rule (tasks.md): while `pinnedDigest` is "RECORD" the digest test prints the computed digest and records an
// issue (`SonataFixtures.checkPin`, the line "SurfaceSonataCoreTests pin replay digest: …"); the lead pins the value
// after two agreeing host runs.
//
// Level defined here: r03-g14-r-roomy, sf-11's values (research S7) with budget 7, so its 7-turn witness fits. The
// counterexample, keeper and seeded levels are the solver suite's (`SonataSolverFixtures`, written in parallel by
// another agent); every use goes through `ReplayLevels` below, the one place to reconcile. No brute force and no turn
// builder of its own: turns come from `SonataFixtures.dials(_:_:)`.
// SonataSolverFixtures members used (ASSUMES, to reconcile with the solver test file):
//   - `cxLine()`, `cxFlag()`, `cxStop()`, `cxKeep()`, `cxCheap()`, `cxStill()` (throwing or not) ->
//     SurfaceSonataLevel
//   - `sfLevels()` (throwing or not) -> [SurfaceSonataLevel]: r03-g14-sf-01 … 20, found here by id
// Explicit types, plain loops; no mutating call inside an expectation.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SurfaceSonataCore

/// The solver suite's levels used here; the only place that names `SonataSolverFixtures`.
private enum ReplayLevels {
    /// r03-g14-cx-line: frequency is a line (3 turns f0 −1, not 1 turn f0 +1).
    static func line() throws -> SurfaceSonataLevel { try SonataSolverFixtures.cxLine() }
    /// r03-g14-cx-flag: cx-steep's data marked `certifiedImpossible`; physically solvable in 4 turns.
    static func flag() throws -> SurfaceSonataLevel { try SonataSolverFixtures.cxFlag() }
    /// r03-g14-cx-stop: the contrast skips a stop and a still-solving turn.
    static func stop() throws -> SurfaceSonataLevel { try SonataSolverFixtures.cxStop() }
    /// r03-g14-cx-keep: the keeper's tie order.
    static func keep() throws -> SurfaceSonataLevel { try SonataSolverFixtures.cxKeep() }
    /// r03-g14-cx-cheap: least cost before fewest changed entries.
    static func cheap() throws -> SurfaceSonataLevel { try SonataSolverFixtures.cxCheap() }
    /// r03-g14-cx-still: 22 of 48 settings solve; from frequency 3 phase 4 every turn still solves.
    static func still() throws -> SurfaceSonataLevel { try SonataSolverFixtures.cxStill() }
    /// The 20 seeded levels r03-g14-sf-01 … 20.
    static func seeded() throws -> [SurfaceSonataLevel] { try SonataSolverFixtures.sfLevels() }
}

@Suite struct SurfaceSonataReplayTests {
    typealias Level = SurfaceSonataLevel
    typealias Membrane = SurfaceSonataMembrane
    typealias Puzzle = SurfaceSonataPuzzle
    typealias Play = SurfaceSonataPlay
    typealias Action = SurfaceSonataAction
    typealias Reason = ActionRejected.Reason
    typealias Replay = SurfaceSonataReplay
    typealias Solver = SurfaceSonataSolver
    typealias F = SonataFixtures

    /// The pinned digest of ``script()`` on r03-g14-fx-small. "RECORD" until the lead pins the value printed by two
    /// agreeing host runs (T-R03G1402-007); the simulators must reproduce it.
    static let pinnedDigest: String = "88d1dc0e1acbe697730d1b6e5160e57e6960a4c239b08ba319d379d24da8aaf6"

    /// The most settings a small level may have here (two turnable patches).
    static let settingLimit: Int = 2_304

    /// The solution counts of the independent model (predictions.md §2 and §3, research S7, spec clarify Q5), by id.
    static let modelCounts: [String: Int] = [
        "r03-g14-fx-small": 1, "r03-g14-cx-teeter": 0, "r03-g14-cx-clash": 0, "r03-g14-cx-steep": 1,
        "r03-g14-solo": 2, "r03-g14-wrap": 2, "r03-g14-duo": 1, "r03-g14-beads4": 1, "r03-g14-wide": 3,
        "r03-g14-cx-line": 2, "r03-g14-cx-flag": 1, "r03-g14-cx-stop": 8, "r03-g14-cx-keep": 4,
        "r03-g14-cx-cheap": 24, "r03-g14-cx-still": 22,
        "r03-g14-sf-01": 0, "r03-g14-sf-02": 0, "r03-g14-sf-03": 0, "r03-g14-sf-04": 0, "r03-g14-sf-05": 0,
        "r03-g14-sf-06": 0, "r03-g14-sf-07": 8, "r03-g14-sf-08": 0, "r03-g14-sf-09": 469, "r03-g14-sf-10": 1,
        "r03-g14-sf-11": 20, "r03-g14-sf-12": 0, "r03-g14-sf-13": 18, "r03-g14-sf-14": 2, "r03-g14-sf-15": 2,
        "r03-g14-sf-16": 13, "r03-g14-sf-17": 11, "r03-g14-sf-18": 1, "r03-g14-sf-19": 1, "r03-g14-sf-20": 1,
    ]

    // MARK: - Levels

    /// The small levels: the R03-G14-01 fixtures of at most ``settingLimit`` settings, then the solver suite's
    /// counterexamples, keeper levels, cx-still and seeded levels whose ids are not already listed.
    static func smallLevels() throws -> [Level] {
        var result: [Level] = []
        var seen: Set<String> = []
        for level in try F.fixtures() where level.settingCount <= Self.settingLimit {
            result.append(level)
            seen.insert(level.id)
        }
        var more: [Level] = [try ReplayLevels.line(), try ReplayLevels.flag(), try ReplayLevels.stop()]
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

    /// The seeded level of id `id` (for example "r03-g14-sf-11"), or nil.
    static func seeded(_ id: String) throws -> Level? {
        for level in try ReplayLevels.seeded() where level.id == id { return level }
        return nil
    }

    /// sf-11's values (research S7: amplitudes 4, 3, frequencies 1, 2, phases 9, 9, nothing pinned, one bead on 13
    /// with cradle 2 … 4) with another id and budget.
    static func sf11Values(id: String, budget: Int) throws -> Level {
        try Level(id: id, amplitudes: [4, 3], frequencies: [1, 2], phases: [9, 9], pinned: [], beads: [13],
                  cradleStarts: [2], cradleLengths: [3], budget: budget)
    }

    // MARK: - Helpers

    /// The dial turn of `control` by `direction` (`SonataFixtures.dials`); nil for a direction other than ±1.
    static func turn(_ control: Int, _ direction: Int) -> DialTurn? {
        F.dials([control], [direction]).first
    }

    /// The domain sizes of `level`, written out here: 4 and 12 per turnable patch.
    static func sizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        for _ in level.turnablePatches {
            result.append(4)
            result.append(12)
        }
        return result
    }

    /// The solver's witness (solved or trivial, else nil) and certificate (of the witness or an unsolvable result).
    static func outcome(_ level: Level) throws -> (witness: SonataWitness?, certificate: ProductRefutation?) {
        let result: SonataSolverResult = try Solver.solve(level)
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
    static func witness(_ level: Level) throws -> SonataWitness? {
        try outcome(level).witness
    }

    /// The solver's certificate of `level`, or nil.
    static func certificate(_ level: Level) throws -> ProductRefutation? {
        try outcome(level).certificate
    }

    /// `witness` with its target and moves replaced, every other field kept.
    static func rebuilt(_ witness: SonataWitness, target: SonataSetting, moves: [DialTurn]) -> SonataWitness {
        SonataWitness(target: target, moves: moves, changedEntries: witness.changedEntries,
                      solutionCount: witness.solutionCount, work: witness.work, contrast: witness.contrast,
                      certificate: witness.certificate, contradictsFlag: witness.contradictsFlag)
    }

    /// A hand-made witness of `moves` to `target` (no contrast, no certificate).
    static func handWitness(target: SonataSetting, moves: [DialTurn]) -> SonataWitness {
        SonataWitness(target: target, moves: moves, changedEntries: 0, solutionCount: 1, work: 1, contrast: nil,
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

    // MARK: - Certificates (T-R03G1402-005, SC-R03G1402-004)

    @Test func certificatesProveTheSolverAndModelCounts() throws {
        var checked: Int = 0
        var unique: Int = 0
        var multiple: Int = 0
        var none: Int = 0
        for level in try Self.smallLevels() {
            let found: (witness: SonataWitness?, certificate: ProductRefutation?) = try Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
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
        // Nine R03-G14-01 fixtures, six solver-suite levels and 20 seeded levels.
        #expect(checked == 35)
        #expect(unique == 9)
        #expect(multiple == 16)
        #expect(none == 10)
    }

    @Test func namedLevelsAreProven() throws {
        let cases: [(Level, Int)] = [
            (try F.fxSmall(), 1), (try F.cxTeeter(), 0), (try F.cxClash(), 0), (try F.cxSteep(), 1),
            (try F.solo(), 2), (try F.wrap(), 2), (try F.duo(), 1), (try F.beads4(), 1), (try F.wide(), 3),
            (try ReplayLevels.line(), 2), (try ReplayLevels.flag(), 1), (try ReplayLevels.stop(), 8),
            (try ReplayLevels.keep(), 4), (try ReplayLevels.cheap(), 24),
        ]
        for (level, count) in cases {
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == count, "\(level.id)")
        }
        // fx-small: entries (f0 − 1, p0, f1 − 1, p1); the solution frequencies 4, 3, phases 1, 2.
        let small: ProductRefutation? = try Self.certificate(try F.fxSmall())
        let smallExpected: [[Int]] = [[3, 1, 2, 2]]
        #expect(small?.solutions == smallExpected)
        let smallSizes: [Int] = [4, 12, 4, 12]
        #expect(small?.domainSizes == smallSizes)
        if let small {
            let split: [Int] = Self.deadEndSplit(small)
            let expected: [Int] = [11, 2_292, 0]
            #expect(split == expected, "fx-small dead ends by constraint")
        }
        // The impossible fixtures are unsolvable, never a witness, with the model's dead-end split.
        let teeter: Level = try F.cxTeeter()
        let clash: Level = try F.cxClash()
        let splits: [(Level, [Int])] = [(teeter, [6, 42, 0]), (clash, [0, 43, 5])]
        for (level, expected) in splits {
            let result: SonataSolverResult = try Solver.solve(level)
            guard case .unsolvable(let work, let certificate?) = result else {
                Issue.record("\(level.id) must be unsolvable with a certificate, got \(result)")
                continue
            }
            #expect(work == 53, "\(level.id): work")
            #expect(certificate.entries.count == 48, "\(level.id): entries")
            #expect(certificate.solutions.isEmpty, "\(level.id): no listed solution")
            #expect(Self.deadEndSplit(certificate) == expected, "\(level.id): dead ends by constraint")
            #expect(level.certifiedImpossible, "\(level.id) carries the flag")
        }
    }

    @Test func wrongDomainSizesAreRefused() throws {
        let small: Level = try F.fxSmall()
        guard let certificate = try Self.certificate(small) else {
            Issue.record("no certificate")
            return
        }
        // The pairs swapped (12, 4), the membrane's 48 per patch, a patch fewer, a patch more, a phase ring of 11.
        let wrong: [[Int]] = [[12, 4, 12, 4], [48, 48], [4, 12], [4, 12, 4, 12, 4, 12], [4, 11, 4, 12]]
        for sizes in wrong {
            let changed: ProductRefutation = ProductRefutation(domainSizes: sizes, entries: certificate.entries)
            let error: RefutationError? = Self.refusal(small, changed)
            if case .size = error {} else {
                Issue.record("\(sizes): expected a size refusal, got \(String(describing: error))")
            }
            #expect(error?.reasonCode == "vc.refutation.size", "\(sizes)")
        }
        // Another level's certificate (cx-teeter: sizes 4, 12).
        if let other = try Self.certificate(try F.cxTeeter()) {
            if case .size = Self.refusal(small, other) {} else { Issue.record("expected a size refusal (cx-teeter)") }
        }
    }

    @Test func deadEndThatSolvesIsRefused() throws {
        var tampered: Int = 0
        for level in [try F.fxSmall(), try F.solo(), try ReplayLevels.line()] {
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
            // The root (empty prefix) covers every setting but is never refuted: a short prefix decides no height.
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
        for level in [try F.fxSmall(), try F.cxTeeter(), try F.cxClash()] {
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
        for level in [try F.fxSmall(), try F.cxTeeter(), try F.cxClash()] {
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

    // MARK: - Contrast (T-R03G1402-005, SC-R03G1402-005)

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
                    #expect(Membrane.physicalJudge(level, next) == .solved, "\(level.id): \(move) still solves")
                }
                continue
            }
            let listed: [DialTurn] = puzzle.moves(in: found.target)
            #expect(listed.contains(contrast.move), "\(level.id): the contrast is a listed turn")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is accepted by apply")
                continue
            }
            let judged: SonataJudgement = Membrane.physicalJudge(level, moved)
            #expect(judged != .solved, "\(level.id): the contrast does not solve")
            #expect(judged == contrast.reason, "\(level.id): reason of the physical judgement")
            contrasts += 1
            var actions: [Action] = Replay.actions(for: found, in: level)
            actions.removeLast()
            let n: Int = found.moves.count
            if let extra = Replay.action(contrast.move, in: level, tick: n + 1) {
                actions.append(extra)
            } else {
                Issue.record("\(level.id): the contrast has a dial id")
            }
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
        #expect(contrasts >= 15)
        #expect(failed >= 10)
    }

    @Test func smallFixtureContrastIsFrequencyDown() throws {
        let level: Level = try F.fxSmall()
        guard let found = try Self.witness(level), let contrast = found.contrast else {
            Issue.record("fx-small has a witness with a contrast")
            return
        }
        #expect(found.target == F.fxSolution)
        #expect(found.moves == F.fxWitness)
        #expect(contrast.move == Self.turn(0, -1), "f0 −1 (f0 +1 is past the stop at 4)")
        let reason: SonataJudgement = .unsettled(teetering: [], outside: [0, 1], colliding: [1, 2])
        #expect(contrast.reason == reason)
        #expect(contrast.reason.canonicalText == "unsettled::0,1:1,2")
        var actions: [Action] = Replay.actions(for: found, in: level)
        actions.removeLast()
        actions.append(.turn(dial: "f0", direction: -1, tick: 5))
        actions.append(.commit(tick: 6))
        var play: Play = Play(level: level)
        for action in actions { _ = play.apply(action) }
        #expect(play.outcome == .failedCommit(reason))
        #expect(play.moves == 5)
    }

    @Test func stopAndLineContrasts() throws {
        let unsettledOutside: SonataJudgement = .unsettled(teetering: [], outside: [0], colliding: [])
        // cx-stop: target frequency 4 phase 8 after p0 −1 twice; f0 +1 is past the stop, f0 −1 still solves, so the
        // contrast is p0 +1.
        let stop: Level = try ReplayLevels.stop()
        if let found = try Self.witness(stop), let contrast = found.contrast {
            let target: SonataSetting = SonataSetting(frequencies: [4], phases: [8])
            #expect(found.target == target, "cx-stop target")
            #expect(found.moves == F.dials([1, 1], [-1, -1]), "cx-stop p0 −1 twice")
            #expect(contrast.move == Self.turn(1, 1), "cx-stop p0 +1")
            #expect(contrast.reason == unsettledOutside)
            #expect(contrast.reason.canonicalText == "unsettled::0:")
            if let down = Self.turn(0, -1), let skipped = Puzzle(level: stop).apply(down, to: found.target) {
                #expect(Membrane.physicalJudge(stop, skipped) == .solved, "f0 −1 still solves")
            } else {
                Issue.record("cx-stop: f0 −1 applies at the target")
            }
            var actions: [Action] = Replay.actions(for: found, in: stop)
            actions.removeLast()
            actions.append(.turn(dial: "p0", direction: 1, tick: 3))
            actions.append(.commit(tick: 4))
            var play: Play = Play(level: stop)
            for action in actions { _ = play.apply(action) }
            #expect(play.outcome == .failedCommit(unsettledOutside), "cx-stop failed commit")
        } else {
            Issue.record("cx-stop has a witness with a contrast")
        }
        // cx-line: target frequency 1 phase 5 after f0 −1 three times; the contrast f0 +1.
        let line: Level = try ReplayLevels.line()
        if let found = try Self.witness(line), let contrast = found.contrast {
            let target: SonataSetting = SonataSetting(frequencies: [1], phases: [5])
            #expect(found.target == target, "cx-line target")
            #expect(found.moves == F.dials([0, 0, 0], [-1, -1, -1]), "cx-line f0 −1 three times")
            #expect(contrast.move == Self.turn(0, 1), "cx-line f0 +1")
            #expect(contrast.reason == unsettledOutside)
            var actions: [Action] = Replay.actions(for: found, in: line)
            actions.removeLast()
            actions.append(.turn(dial: "f0", direction: 1, tick: 4))
            actions.append(.commit(tick: 5))
            var play: Play = Play(level: line)
            for action in actions { _ = play.apply(action) }
            #expect(play.outcome == .failedCommit(contrast.reason), "cx-line failed commit")
        } else {
            Issue.record("cx-line has a witness with a contrast")
        }
    }

    @Test func stillLevelFromItsSolvingStartHasNoContrast() throws {
        let still: Level = try ReplayLevels.still()
        let start: SonataSetting = SonataSetting(frequencies: [3], phases: [4])
        let result: SonataSolverResult = try Solver.solve(still, start: start)
        guard case .trivial(let found) = result else {
            Issue.record("cx-still from frequency 3 phase 4 is trivial, got \(result)")
            return
        }
        #expect(found.moves.isEmpty)
        #expect(found.contrast == nil)
        #expect(found.target == start)
        let puzzle: Puzzle = Puzzle(level: still)
        let turns: [DialTurn] = puzzle.moves(in: start)
        #expect(turns.count == 4, "f0 ±1 and p0 ±1")
        for move in turns {
            guard let next = puzzle.apply(move, to: start) else {
                Issue.record("\(move) applies")
                continue
            }
            #expect(Membrane.physicalJudge(still, next) == .solved, "\(move) still solves")
        }
    }

    // MARK: - Witness checks (T-R03G1402-005, FR-R03G1402-009)

    @Test func everyWitnessWithinBudgetVerifies() throws {
        var verified: Int = 0
        for level in try Self.smallLevels() {
            guard let found = try Self.witness(level) else { continue }
            let expected: Bool = found.moveCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            let reached: SonataSetting? = PuzzleReplay.replayed(Puzzle(level: level), moves: found.moves,
                                                                from: level.startSetting)
            #expect(reached == found.target, "\(level.id): the turns reach the target")
            #expect(Puzzle(level: level).isBoard(found.target), "\(level.id): the target is a board")
            #expect(Replay.turnCount(from: level.startSetting, to: found.target) == found.moveCount,
                    "\(level.id): the line plus ring distance sum")
        }
        // 25 solved levels: all but cx-flag, sf-11 and sf-20 fit their budgets.
        #expect(verified == 22)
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
            guard let patch = level.turnablePatches.first else { continue }
            var target: SonataSetting = found.target
            target.phases[patch] = (target.phases[patch] + 1) % 12
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: target, moves: found.moves)),
                    "\(level.id): target off by one phase step")
            tampered += 1
        }
        #expect(tampered >= 15)
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() throws {
        // sf-11 needs 7 turns with a budget of 6, sf-20 8 with 7: the play refuses the last turn.
        let cases: [(String, Int, Int)] = [("r03-g14-sf-11", 7, 6), ("r03-g14-sf-20", 8, 7)]
        for (id, turns, budget) in cases {
            guard let level = try Self.seeded(id), let found = try Self.witness(level) else {
                Issue.record("\(id) is a solvable seeded level")
                continue
            }
            #expect(level.budget == budget, "\(id): budget")
            #expect(found.moveCount == turns, "\(id): turns")
            #expect(!Replay.verify(level, witness: found), "\(id): over budget")
            let reached: SonataSetting? = PuzzleReplay.replayed(Puzzle(level: level), moves: found.moves,
                                                                from: level.startSetting)
            #expect(reached == found.target, "\(id): the puzzle check still holds")
            var play: Play = Play(level: level)
            var reasons: [Reason] = []
            for action in Replay.actions(for: found, in: level) {
                if case .failure(let rejection) = play.apply(action) { reasons.append(rejection.reason) }
            }
            let expectedReasons: [Reason] = [.budgetExhausted]
            #expect(reasons == expectedReasons, "\(id): refusals")
            #expect(play.outcome != .solved, "\(id): not solved")
        }
        // sf-11's values with budget 7: the same witness verifies; budget 6 rebuilds the seeded level exactly.
        guard let sf11 = try Self.seeded("r03-g14-sf-11"), let found = try Self.witness(sf11) else { return }
        let transcribed: Level = try Self.sf11Values(id: "r03-g14-sf-11", budget: 6)
        #expect(transcribed == sf11, "research S7 values")
        let roomy: Level = try Self.sf11Values(id: "r03-g14-r-roomy", budget: 7)
        #expect(Replay.verify(roomy, witness: found))
    }

    @Test func impossibleMarkedLevelDoesNotVerify() throws {
        let steep: Level = try F.cxSteep()
        guard let plain = try Self.witness(steep) else {
            Issue.record("cx-steep is solvable")
            return
        }
        #expect(Replay.verify(steep, witness: plain))
        let flagged: Level = try ReplayLevels.flag()
        guard let found = try Self.witness(flagged) else {
            Issue.record("cx-flag is physically solvable")
            return
        }
        #expect(found.contradictsFlag)
        #expect(found.moves == F.dials([1, 1, 1, 1], [-1, -1, -1, -1]), "p0 −1 four times")
        #expect(found.moveCount <= flagged.budget)
        #expect(!Replay.verify(flagged, witness: found))
        var play: Play = Play(level: flagged)
        for action in Replay.actions(for: found, in: flagged) { _ = play.apply(action) }
        #expect(play.outcome == .impossible)
        #expect(play.setting == found.target)
    }

    @Test func actionListIsAsStated() throws {
        let level: Level = try F.fxSmall()
        let short: SonataWitness = Self.handWitness(target: F.fxSolution, moves: F.fxWitness)
        let expected: [Action] = [
            .turn(dial: "p0", direction: -1, tick: 1), .turn(dial: "f1", direction: 1, tick: 2),
            .turn(dial: "f1", direction: 1, tick: 3), .turn(dial: "p1", direction: -1, tick: 4), .commit(tick: 5),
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
        let long: SonataWitness = Self.handWitness(target: F.fxSolution, moves: around)
        #expect(long.moveCount == 6)
        #expect(!Replay.verify(level, witness: long))
        var play: Play = Play(level: level)
        for action in Replay.actions(for: long, in: level) { _ = play.apply(action) }
        #expect(play.outcome == .solved)
        // No turns: only a commit, of a start that does not solve.
        let none: SonataWitness = Self.handWitness(target: level.startSetting, moves: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: none, in: level) == commitOnly)
        #expect(!Replay.verify(level, witness: none))
        // Targets that are not boards: a phase of 12, a frequency of 5, the pinned patch 2 moved, a patch missing.
        let offRing: SonataSetting = SonataSetting(frequencies: [4, 3, 2], phases: [13, 2, 1])
        let offStop: SonataSetting = SonataSetting(frequencies: [5, 3, 2], phases: [1, 2, 1])
        let movedPin: SonataSetting = SonataSetting(frequencies: [4, 3, 3], phases: [1, 2, 1])
        let missing: SonataSetting = SonataSetting(frequencies: [4, 3], phases: [1, 2])
        for target in [offRing, offStop, movedPin, missing] {
            #expect(!Replay.verify(level, witness: Self.handWitness(target: target, moves: F.fxWitness)),
                    "\(target.line) is not a board")
        }
        // A control past the last patch has no dial id: left out of the actions, its tick unused.
        if let outside = Self.turn(6, 1) {
            #expect(Replay.action(outside, in: level, tick: 1) == nil)
            let stray: SonataWitness = Self.handWitness(target: level.startSetting, moves: [outside])
            let strayExpected: [Action] = [.commit(tick: 2)]
            #expect(Replay.actions(for: stray, in: level) == strayExpected)
            #expect(!Replay.verify(level, witness: stray))
        } else {
            Issue.record("control 6 +1 is a dial turn")
        }
    }

    // MARK: - Replay digest (T-R03G1402-007, FR-R03G1402-010)

    /// The plan's 20 actions on r03-g14-fx-small (budget 8; frequencies 4, 1, 2, phases 2, 3, 1; patch 2 pinned; only
    /// frequencies 4, 3, 2 with phases 1, 2, 1 solve). Comments give the refusal or the setting and moves after.
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.undo(tick: 0))                                  // 1: refused: nothingToUndo
        s.append(.redo(tick: 0))                                  // 2: refused: nothingToRedo
        s.append(.turn(dial: "f0", direction: 1, tick: 1))        // 3: refused: frequencyStop (4 is the top)
        s.append(.turn(dial: "f2", direction: 1, tick: 1))        // 4: refused: pinnedPatch
        s.append(.turn(dial: "p3", direction: 1, tick: 1))        // 5: refused: unknownDial (no patch 3)
        s.append(.turn(dial: "p0", direction: 2, tick: 1))        // 6: refused: badDirection
        s.append(.turn(dial: "p0", direction: -1, tick: 1))       // 7: f 4 1 2, p 1 3 1; 1 move
        s.append(.turn(dial: "f1", direction: 1, tick: 1))        // 8: refused: staleTick
        s.append(.commit(tick: 2))                                // 9: failedCommit unsettled::0:, play open
        s.append(.turn(dial: "f1", direction: 1, tick: 3))        // 10: f 4 2 2; 2
        s.append(.turn(dial: "f1", direction: 1, tick: 4))        // 11: f 4 3 2; 3
        s.append(.turn(dial: "p1", direction: 1, tick: 5))        // 12: p 1 4 1; 4
        s.append(.turn(dial: "p1", direction: 1, tick: 6))        // 13: p 1 5 1; 5
        s.append(.turn(dial: "p1", direction: -1, tick: 7))       // 14: p 1 4 1; 6
        s.append(.turn(dial: "p1", direction: -1, tick: 8))       // 15: p 1 3 1; 7
        s.append(.turn(dial: "p1", direction: -1, tick: 9))       // 16: p 1 2 1 (the solution); 8
        s.append(.turn(dial: "f01", direction: 1, tick: 10))      // 17: refused: unknownDial (leading zero)
        s.append(.turn(dial: "p0", direction: 1, tick: 10))       // 18: refused: budgetExhausted
        s.append(.commit(tick: 11))                               // 19: solved
        s.append(.undo(tick: 12))                                 // 20: refused: levelEnded
        return s
    }

    /// The plan's expected kind of each action of ``script()``: `accepted`, `failedCommit`, `solved`, or the
    /// refusal reason's raw value.
    static let expectedKinds: [String] = [
        "nothingToUndo", "nothingToRedo", "frequencyStop", "pinnedPatch", "unknownDial", "badDirection", "accepted",
        "staleTick", "failedCommit", "accepted", "accepted", "accepted", "accepted", "accepted", "accepted",
        "accepted", "unknownDial", "budgetExhausted", "solved", "levelEnded",
    ]

    /// After each action of ``script()`` (the plan's table): patch 1's frequency (patch 0 stays 4, patch 2 stays 2).
    static let expectedFrequency1: [Int] = [1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3]
    /// After each action: patch 0's phase (patch 2 stays 1).
    static let expectedPhase0: [Int] = [2, 2, 2, 2, 2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
    /// After each action: patch 1's phase.
    static let expectedPhase1: [Int] = [3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 4, 5, 4, 3, 2, 2, 2, 2, 2]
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
            let expected: SonataSetting = SonataSetting(
                frequencies: [4, Self.expectedFrequency1[index], 2],
                phases: [Self.expectedPhase0[index], Self.expectedPhase1[index], 1])
            #expect(play.setting == expected, "setting after action \(index + 1)")
            #expect(play.moves == Self.expectedMoves[index], "moves after action \(index + 1)")
            if index == 8 {
                let judged: SonataJudgement = .unsettled(teetering: [], outside: [0], colliding: [])
                #expect(Membrane.physicalJudge(level, play.setting) == judged)
                #expect(play.outcome == .failedCommit(judged), "the first commit fails, play open")
                #expect(play.outcome.canonicalText == "failedCommit unsettled::0:")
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
        #expect(reasons.isSubset(of: Set(kinds)))
        #expect(play.setting == F.fxSolution)
        #expect(play.moves == 8)
        #expect(play.outcome == .solved)
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try F.fxSmall()
        let hash: String = Replay.digest(level, actions: Self.script())
        #expect(hash.count == 64)
        if Self.pinnedDigest == "RECORD" { print("RECORD SurfaceSonataReplayTests replay digest: \(hash)") }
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
        #expect(lines[15] != lines[11], "same setting, more moves spent")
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
        // Action 7 with +1: p0 turns 2 → 3 instead of 2 → 1, so the final setting no longer solves.
        var changed: [Action] = actions
        changed[6] = .turn(dial: "p0", direction: 1, tick: 1)
        let changedDigest: String = Replay.digest(level, actions: changed)
        #expect(changedDigest != first)
        var changedPlay: Play = Play(level: level)
        for action in changed { _ = changedPlay.apply(action) }
        #expect(changedPlay.outcome != .solved, "phase 3 on patch 0 does not solve")
    }

    // MARK: - Shared pipeline (T-R03G1402-007, FR-R03G1402-012, SC-R03G1402-007)

    @Test func certifyAgreesWithWitnesses() throws {
        var certified: Int = 0
        var uniqueLevels: Int = 0
        for level in try Self.smallLevels() {
            guard !level.certifiedImpossible, let found = try Self.witness(level), found.isUnique,
                  found.moveCount >= 1 else { continue }
            uniqueLevels += 1
            let rules: Puzzle = Puzzle(level: level)
            let branching: Int = max(1, 4 * level.turnablePatches.count)
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: found.moveCount,
                                                            maxBranching: branching, nodeBudget: 1_000_000)
            let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                rulesID: rules.rulesID, start: level.startSetting, solution: found.moves, budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(stored, rules: rules)
            #expect(certificate.verdict == .valid, "\(level.id): verdict")
            #expect(certificate.shortest == found.moveCount, "\(level.id): shortest")
            if certificate.verdict == .valid && certificate.shortest == found.moveCount { certified += 1 }
        }
        // fx-small, cx-steep, duo, beads4, sf-10, sf-18, sf-19 and sf-20 (cx-flag is flagged).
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
        // fx-small: 4 turns, work 2,549 (predictions.md §2).
        if let small = try Self.witness(try F.fxSmall()) {
            let parts: (solution: [DialTurn], shortest: Int, explored: Int) = Replay.pipelineParts(small)
            #expect(parts.solution == F.fxWitness)
            #expect(parts.shortest == 4)
            #expect(parts.explored == 2_549)
        }
    }
}
