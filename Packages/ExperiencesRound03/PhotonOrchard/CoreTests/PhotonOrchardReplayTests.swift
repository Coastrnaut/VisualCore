// PhotonOrchardReplayTests — feature R03-G17-02 T-R03G1702-005 and T-R03G1702-007 (agent B) (User Stories 3, 4 and
// 5; FR-R03G1702-009, 010, 012; SC-R03G1702-004, 005, 006, 007; research S5, S7; contracts/photon-orchard-solver.md).
// The public checks of Photon Orchard's solver output, the replay digest and the shared pipeline:
// - Certificates: every certificate of the small levels (``ReplayLevels/small()``: the ten R03-G17-01 fixtures, then
//   cx-flag, cx-tight, cx-spare, cx-still and the 20 seeded sf-* levels; 34 levels) is accepted by
//   `verifyCertificate`, which returns the solver suite's brute-force count and the independent model's count (spec
//   §Model predictions and §Counterexamples, research S7): 16 unique, 8 with several solutions (cx-spare 6), 10
//   unsolvable (cx-twin with 6 entries, 5 lost and 1 wrong hue; tall, slab, duo and cube with one root dead end each).
//   Refused: wrong domain sizes (5, 7, one size too many, one too few, another level's certificate), a dead end that
//   does not violate its constraint (a listed solution turned into a dead end under every constraint number −1 … 3,
//   and tall's root dead end moved to constraint 0), a gap (one entry dropped), an overlap, a missing last entry and a
//   listed solution that does not solve.
// - Contrast: every reported contrast is listed by `moves(in:)`, accepted by `apply`, does not solve, and its reason
//   equals `physicalJudge` of its setting; where witness turns + 1 ≤ budget and the level is not
//   `certifiedImpossible`, the witness actions, the contrast as one action and a commit give exactly
//   `failedCommit(reason)` (24 contrasts, 19 such levels). fx-small: p0 +1 "unripe:0::0"; cx-spare: p1 +1
//   "unripe:0::0" (p0 ±1 at the target still solve and are skipped); cx-loop: p0 +1 "unripe:::0". cx-still from its
//   solving start has no contrast: every turn from it still solves.
// - Witness checks: `verify` is true for every witness within budget (22 of 24); false for a dropped turn, a target off
//   by one direction step, a witness needing more turns than the budget (cx-tight: 3 > 2) and a `certifiedImpossible`
//   level (cx-flag); false for seven turns where five suffice, though the play solves; false for targets that are not
//   boards. `actions(for:in:)` gives the stated list and leaves out a control of no prism.
// - Replay digest: the plan's 21-action list on r03-g17-fx-small has a pinned digest (RECORD rule) and each action's
//   accept or refusal kind, prism directions and move count equal the plan's table; the digest equals
//   `FingerprintChain.digest` of the fingerprints collected here; one changed action (action 6 with −1) changes it.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness turns (minLength 1, maxLength = turn
//   count, branching 2 per turnable prism, nodeBudget 1,000,000) gives `valid` with shortest equal to the turn count on
//   every small unique level not flagged impossible (15, at least 5), and the turn count equals the solver suite's
//   breadth-first count; `pipelineParts` gives (turns, turn count, work).
//
// Pinning rule (tasks.md): while `pinnedDigest` is "RECORD" the digest test prints the computed digest and records an
// issue (`OrchardFixtures.checkPin`, the line "PhotonOrchardCoreTests pin replay digest: …"); the lead pins the value
// after two agreeing host runs.
//
// No level is defined here. The model levels, the seeded levels, the brute force and the breadth-first count are the
// solver suite's (`PhotonSolverFixtures`, written in parallel by agent A); every use goes through `ReplayLevels`
// below, the one place to reconcile. No brute force and no turn builder of its own: turns come from
// `OrchardFixtures.turns`.
// PhotonSolverFixtures members used (per the lead's brief):
//   - `cxFlag()`, `cxTight()`, `cxSpare()`, `cxStill()` -> PhotonOrchardLevel (throwing), `cxStillSolvingStart`
//   - `seeded()` -> [PhotonOrchardLevel] (throwing; r03-g17-sf-01 … 20)
//   - `brute(_:start:)` -> PhotonBrute (`solutions`, `minCost`), judged by the plain evaluation only
//   - `bfsMoves(_:from:)`, the breadth-first move count to a solving setting
// Explicit types, plain loops; no mutating call inside an expectation.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhotonOrchardCore

/// The solver suite's levels, brute force and breadth-first count used here; the only place that names
/// `PhotonSolverFixtures`.
private enum ReplayLevels {
    typealias Level = PhotonOrchardLevel

    /// r03-g17-cx-flag: cx-stop's data marked `certifiedImpossible`; physically solvable in 3 turns.
    static func flag() throws -> Level { try PhotonSolverFixtures.cxFlag() }
    /// r03-g17-cx-tight: cx-stop's data with budget 2; its 3-turn witness exceeds the budget.
    static func tight() throws -> Level { try PhotonSolverFixtures.cxTight() }
    /// r03-g17-cx-spare: 6 of 36 settings solve; the contrast skips turns that still solve.
    static func spare() throws -> Level { try PhotonSolverFixtures.cxSpare() }
    /// r03-g17-cx-still: 3 of 6 settings solve (+x, +y, −z).
    static func still() throws -> Level { try PhotonSolverFixtures.cxStill() }
    /// cx-still's solving start: prism 0 at +x.
    static func stillSolvingStart() -> PhotonSetting { PhotonSolverFixtures.cxStillSolvingStart }

    /// The small levels: the ten R03-G17-01 fixtures, cx-flag, cx-tight, cx-spare, cx-still and r03-g17-sf-01 … 20.
    static func small() throws -> [Level] {
        var result: [Level] = try OrchardFixtures.fixtures()
        result.append(try flag())
        result.append(try tight())
        result.append(try spare())
        result.append(try still())
        let seeded: [Level] = try PhotonSolverFixtures.seeded()
        result.append(contentsOf: seeded)
        return result
    }

    /// The brute-force number of solving settings of `level` from its start (plain judgement only).
    static func bruteCount(_ level: Level) -> Int {
        PhotonSolverFixtures.brute(level, start: level.startSetting).solutions.count
    }

    /// The brute-force fewest moves from the start to a solving setting (ring distance sum), or nil.
    static func bruteMinCost(_ level: Level) -> Int? {
        PhotonSolverFixtures.brute(level, start: level.startSetting).minCost
    }

    /// The breadth-first move count from the start to a solving setting, or nil.
    static func bfsMoves(_ level: Level) -> Int? {
        PhotonSolverFixtures.bfsMoves(level, from: level.startSetting)
    }
}

@Suite struct PhotonOrchardReplayTests {
    typealias Level = PhotonOrchardLevel
    typealias Field = PhotonOrchardField
    typealias Puzzle = PhotonOrchardPuzzle
    typealias Play = PhotonOrchardPlay
    typealias Action = PhotonOrchardAction
    typealias Reason = ActionRejected.Reason
    typealias Replay = PhotonOrchardReplay
    typealias Solver = PhotonOrchardSolver
    typealias F = OrchardFixtures

    /// The pinned digest of ``script()`` on r03-g17-fx-small, pinned by the lead from two agreeing host runs
    /// (T-R03G1702-007); the simulators must reproduce it.
    static let pinnedDigest: String = "8dd66352965fe1669f7f983734390703c213f68960981c65fc6bc55441d8a4a9"

    /// The solution counts of the independent model (spec §Model predictions and §Counterexamples, research S7), by
    /// id.
    static let modelCounts: [String: Int] = [
        "r03-g17-fx-small": 1, "r03-g17-cx-twin": 0, "r03-g17-cx-stop": 1, "r03-g17-cx-loop": 1, "r03-g17-line": 1,
        "r03-g17-tall": 0, "r03-g17-slab": 0, "r03-g17-duo": 0, "r03-g17-cube": 0, "r03-g17-line-long": 1,
        "r03-g17-cx-flag": 1, "r03-g17-cx-tight": 1, "r03-g17-cx-spare": 6, "r03-g17-cx-still": 3,
        "r03-g17-sf-01": 1, "r03-g17-sf-02": 1, "r03-g17-sf-03": 1, "r03-g17-sf-04": 0, "r03-g17-sf-05": 36,
        "r03-g17-sf-06": 1, "r03-g17-sf-07": 216, "r03-g17-sf-08": 0, "r03-g17-sf-09": 1, "r03-g17-sf-10": 1,
        "r03-g17-sf-11": 36, "r03-g17-sf-12": 0, "r03-g17-sf-13": 1, "r03-g17-sf-14": 36, "r03-g17-sf-15": 6,
        "r03-g17-sf-16": 0, "r03-g17-sf-17": 36, "r03-g17-sf-18": 1, "r03-g17-sf-19": 1, "r03-g17-sf-20": 0,
    ]

    // MARK: - Helpers

    /// The dial turn of `control` by `direction` (`OrchardFixtures.turns`); nil for a direction other than ±1.
    static func turn(_ control: Int, _ direction: Int) -> DialTurn? {
        F.turns([control], [direction]).first
    }

    /// The domain sizes of `level`, written out here: 6 per turnable prism.
    static func sizes(_ level: Level) -> [Int] {
        Array(repeating: 6, count: level.turnablePrisms.count)
    }

    /// The solver's witness (solved or trivial, else nil) and certificate (of the witness or an unsolvable result).
    static func outcome(_ level: Level) throws -> (witness: PhotonWitness?, certificate: ProductRefutation?) {
        let result: PhotonSolverResult = try Solver.solve(level)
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
    static func witness(_ level: Level) throws -> PhotonWitness? {
        try outcome(level).witness
    }

    /// The solver's certificate of `level`, or nil.
    static func certificate(_ level: Level) throws -> ProductRefutation? {
        try outcome(level).certificate
    }

    /// `witness` with its target and moves replaced, every other field kept.
    static func rebuilt(_ witness: PhotonWitness, target: PhotonSetting, moves: [DialTurn]) -> PhotonWitness {
        PhotonWitness(target: target, moves: moves, changedEntries: witness.changedEntries,
                      solutionCount: witness.solutionCount, work: witness.work, contrast: witness.contrast,
                      certificate: witness.certificate, contradictsFlag: witness.contradictsFlag)
    }

    /// A hand-made witness of `moves` to `target` (no contrast, no certificate).
    static func handWitness(target: PhotonSetting, moves: [DialTurn]) -> PhotonWitness {
        PhotonWitness(target: target, moves: moves, changedEntries: 0, solutionCount: 1, work: 1, contrast: nil,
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

    /// The index and prefix of the first dead end of `certificate` whose prefix is full length, or nil.
    static func firstFullDeadEnd(_ certificate: ProductRefutation) -> (index: Int, prefix: [Int])? {
        let full: Int = certificate.domainSizes.count
        for (position, entry) in certificate.entries.enumerated() {
            if case .deadEnd(let found, _) = entry, found.count == full { return (index: position, prefix: found) }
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
    /// on a fresh play of `level`; returns the play, the number of refused actions and whether `extra` had a prism id.
    static func playWithContrast(_ level: Level, _ found: PhotonWitness,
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

    // MARK: - Certificates (T-R03G1702-005, SC-R03G1702-004)

    @Test func certificatesProveTheBruteForceAndModelCounts() throws {
        var checked: Int = 0
        var unique: Int = 0
        var multiple: Int = 0
        var none: Int = 0
        for level in try ReplayLevels.small() {
            let found: (witness: PhotonWitness?, certificate: ProductRefutation?) = try Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            let brute: Int = ReplayLevels.bruteCount(level)
            #expect(proven == brute, "\(level.id): the brute-force count")
            #expect(certificate.solutions.count == proven, "\(level.id): listed solutions")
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
        // Ten R03-G17-01 fixtures, four model levels and 20 seeded levels (the model: 16 unique, 8 several, 10 none).
        #expect(checked == 34)
        #expect(unique == 16)
        #expect(multiple == 8)
        #expect(none == 10)
    }

    @Test func uniqueSeveralAndImpossibleLevelsAreProven() throws {
        // fx-small: unique; 16 entries (13 lost-beam and 2 wrong-hue dead ends, and the solution 1, 2, 5).
        let fx: Level = try F.fxSmall()
        if let small = try Self.certificate(fx) {
            let proven: Int = try Replay.verifyCertificate(fx, small)
            #expect(proven == 1, "fx-small: unique")
            let expected: [[Int]] = [[1, 2, 5]]
            #expect(small.solutions == expected, "fx-small: the solution")
            let smallSizes: [Int] = [6, 6, 6]
            #expect(small.domainSizes == smallSizes)
            #expect(small.entries.count == 16, "fx-small: entries")
            let split: [Int] = [13, 2, 0]
            #expect(Self.deadEndSplit(small) == split, "fx-small: dead ends by constraint")
        } else {
            Issue.record("fx-small: no certificate")
        }
        // cx-spare: 6 solutions (prism 1 at −x, prism 0 anywhere); 36 entries, 30 lost-beam dead ends.
        let spare: Level = try ReplayLevels.spare()
        if let several = try Self.certificate(spare) {
            let proven: Int = try Replay.verifyCertificate(spare, several)
            #expect(proven == 6, "cx-spare: 6 solutions")
            #expect(several.entries.count == 36, "cx-spare: entries")
            let split: [Int] = [30, 0, 0]
            #expect(Self.deadEndSplit(several) == split, "cx-spare: dead ends by constraint")
            let expected: [[Int]] = [[0, 3], [1, 3], [2, 3], [3, 3], [4, 3], [5, 3]]
            #expect(several.solutions == expected, "cx-spare: prism 1 at −x, prism 0 anywhere")
        } else {
            Issue.record("cx-spare: no certificate")
        }
        // cx-twin: the honest impossible fixture is unsolvable, never a witness; 6 entries (5 lost, 1 wrong hue).
        let twin: Level = try F.cxTwin()
        #expect(twin.certifiedImpossible, "cx-twin carries the flag")
        let result: PhotonSolverResult = try Solver.solve(twin)
        if case .unsolvable(let work, let certificate?) = result {
            #expect(work == 7, "cx-twin: work")
            #expect(certificate.entries.count == 6, "cx-twin: entries")
            #expect(certificate.solutions.isEmpty, "cx-twin: no listed solution")
            let split: [Int] = [5, 1, 0]
            #expect(Self.deadEndSplit(certificate) == split, "cx-twin: dead ends by constraint")
            let proven: Int = try Replay.verifyCertificate(twin, certificate)
            #expect(proven == 0, "cx-twin: proven unsolvable")
        } else {
            Issue.record("cx-twin must be unsolvable with a certificate, got \(result)")
        }
    }

    @Test func rootDeadEndsProveTheFourFlaggedGeometries() throws {
        // tall: wrong hue at the root; slab, duo, cube: a lost beam at the root (spec §Model predictions).
        let levels: [Level] = [try F.tall(), try F.slab(), try F.duo(), try F.cube()]
        let constraints: [Int] = [1, 0, 0, 0]
        var proven: Int = 0
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.certifiedImpossible, "\(level.id) carries the flag")
            let result: PhotonSolverResult = try Solver.solve(level)
            guard case .unsolvable(let work, let certificate?) = result else {
                Issue.record("\(level.id) must be unsolvable with a certificate, got \(result)")
                continue
            }
            #expect(work == 1, "\(level.id): one node")
            let expected: [RefutationEntry] = [.deadEnd(prefix: [], constraint: constraints[index])]
            #expect(certificate.entries == expected, "\(level.id): one root dead end")
            #expect(certificate.domainSizes == Self.sizes(level), "\(level.id): domain sizes")
            let count: Int = try Replay.verifyCertificate(level, certificate)
            #expect(count == 0, "\(level.id): proven unsolvable")
            #expect(ReplayLevels.bruteCount(level) == 0, "\(level.id): brute force")
            if count == 0 { proven += 1 }
        }
        #expect(proven == 4)
        // tall's root dead end under constraint 0: its decided beam is not lost, so the dead end is refused.
        let tall: Level = try F.tall()
        let moved: ProductRefutation = ProductRefutation(domainSizes: [6, 6],
                                                         entries: [.deadEnd(prefix: [], constraint: 0)])
        #expect(Self.refusal(tall, moved) == RefutationError.notViolated(entry: 0))
    }

    @Test func wrongDomainSizesAreRefused() throws {
        let small: Level = try F.fxSmall()
        guard let certificate = try Self.certificate(small) else {
            Issue.record("no certificate")
            return
        }
        // A ring of 5, a ring of 7, one size too many, one size too few.
        let wrong: [[Int]] = [[5, 6, 6], [6, 7, 6], [6, 6, 6, 6], [6, 6]]
        for sizes in wrong {
            let changed: ProductRefutation = ProductRefutation(domainSizes: sizes, entries: certificate.entries)
            let error: RefutationError? = Self.refusal(small, changed)
            if case .size = error {} else {
                Issue.record("\(sizes): expected a size refusal, got \(String(describing: error))")
            }
            #expect(error?.reasonCode == "vc.refutation.size", "\(sizes)")
        }
        // Another level's certificate (cx-twin: one turnable prism).
        if let other = try Self.certificate(try F.cxTwin()) {
            if case .size = Self.refusal(small, other) {} else { Issue.record("expected a size refusal (cx-twin)") }
        } else {
            Issue.record("cx-twin: no certificate")
        }
    }

    @Test func deadEndThatDoesNotViolateIsRefused() throws {
        var tampered: Int = 0
        for level in [try F.fxSmall(), try ReplayLevels.spare(), try F.line()] {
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
        }
        // Constraints −1 … 3 on three levels.
        #expect(tampered == 15)
    }

    @Test func gapOverlapAndIncompleteAreRefused() throws {
        var checked: Int = 0
        for level in [try F.fxSmall(), try F.cxTwin(), try ReplayLevels.spare()] {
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
        // The first full-length dead end listed as a solution instead: it does not solve.
        var checked: Int = 0
        for level in [try F.fxSmall(), try F.cxTwin(), try ReplayLevels.spare()] {
            guard let certificate = try Self.certificate(level),
                  let dead = Self.firstFullDeadEnd(certificate) else {
                Issue.record("\(level.id): a certificate with a full-length dead end")
                continue
            }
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

    // MARK: - Contrast (T-R03G1702-005, SC-R03G1702-005)

    @Test func contrastIsAFailingTurnWithThePhysicalReason() throws {
        var contrasts: Int = 0
        var failed: Int = 0
        for level in try ReplayLevels.small() {
            guard let found = try Self.witness(level) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            guard let contrast = found.contrast else {
                Issue.record("\(level.id): every model witness from the start carries a contrast")
                continue
            }
            let listed: [DialTurn] = puzzle.moves(in: found.target)
            #expect(listed.contains(contrast.move), "\(level.id): the contrast is a listed turn")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is accepted by apply")
                continue
            }
            let judged: PhotonJudgement = Field.physicalJudge(level, moved)
            #expect(judged != .solved, "\(level.id): the contrast does not solve")
            #expect(judged == contrast.reason, "\(level.id): reason of the physical judgement")
            contrasts += 1
            let played: (play: Play, refused: Int, named: Bool) = Self.playWithContrast(level, found, contrast.move)
            #expect(played.named, "\(level.id): the contrast has a prism id")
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
        // The model: all 24 witnesses carry a contrast; 19 fit witness + 1 within the budget and are not flagged
        // (cx-flag is flagged; cx-tight, sf-11, sf-17 and sf-18 spend their budget).
        #expect(contrasts == 24)
        #expect(failed == 19)
    }

    @Test func namedContrasts() throws {
        // fx-small: p0 +1 at the target (+y → +z) leaves fruit 0 dark and loses beam 0.
        let small: Level = try F.fxSmall()
        if let found = try Self.witness(small), let contrast = found.contrast {
            #expect(found.target == F.fxSolution)
            #expect(found.moves == F.fxWitness)
            #expect(contrast.move == Self.turn(0, 1), "fx-small p0 +1")
            let reason: PhotonJudgement = .unripe(dark: [0], bruised: [], lost: [0])
            #expect(contrast.reason == reason)
            #expect(contrast.reason.canonicalText == "unripe:0::0")
            let played: (play: Play, refused: Int, named: Bool) = Self.playWithContrast(small, found, contrast.move)
            #expect(played.refused == 0)
            #expect(played.play.outcome == .failedCommit(reason))
            #expect(played.play.outcome.canonicalText == "failedCommit:unripe:0::0")
            #expect(played.play.moves == 6)
        } else {
            Issue.record("fx-small has a witness with a contrast")
        }
        // cx-spare: target prisms 0, 1 = −x, −x after p1 −1 twice; p0 +1 and p0 −1 (prism 0 is off every beam) still
        // solve and are skipped, so the contrast is p1 +1 (the beam turned −y runs back into its emitter).
        let spare: Level = try ReplayLevels.spare()
        if let found = try Self.witness(spare), let contrast = found.contrast {
            #expect(found.moves == F.turns([1, 1], [-1, -1]), "cx-spare p1 −1 twice")
            #expect(found.target == PhotonSetting(directions: [3, 3, 2]), "cx-spare target")
            #expect(contrast.move == Self.turn(1, 1), "cx-spare p1 +1")
            let reason: PhotonJudgement = .unripe(dark: [0], bruised: [], lost: [0])
            #expect(contrast.reason == reason)
            #expect(contrast.reason.canonicalText == "unripe:0::0")
            for direction in [1, -1] {
                let puzzle: Puzzle = Puzzle(level: spare)
                if let skip = Self.turn(0, direction), let skipped = puzzle.apply(skip, to: found.target) {
                    #expect(Field.physicalJudge(spare, skipped) == .solved, "p0 \(direction) still solves")
                } else {
                    Issue.record("cx-spare: p0 \(direction) applies at the target")
                }
            }
            let played: (play: Play, refused: Int, named: Bool) = Self.playWithContrast(spare, found, contrast.move)
            #expect(played.refused == 0)
            #expect(played.play.outcome == .failedCommit(reason), "cx-spare failed commit")
        } else {
            Issue.record("cx-spare has a witness with a contrast")
        }
        // cx-loop (counterexample 1): target +x after p0 +1 twice; p0 +1 to +y sends beam 0 round a loop.
        let loop: Level = try F.cxLoop()
        if let found = try Self.witness(loop), let contrast = found.contrast {
            #expect(found.moves == F.turns([0, 0], [1, 1]), "cx-loop p0 +1 twice")
            #expect(found.target == PhotonSetting(directions: [0, 4]), "cx-loop target")
            #expect(contrast.move == Self.turn(0, 1), "cx-loop p0 +1")
            let reason: PhotonJudgement = .unripe(dark: [], bruised: [], lost: [0])
            #expect(contrast.reason == reason)
            #expect(contrast.reason.canonicalText == "unripe:::0")
            let played: (play: Play, refused: Int, named: Bool) = Self.playWithContrast(loop, found, contrast.move)
            #expect(played.refused == 0)
            #expect(played.play.outcome == .failedCommit(reason), "cx-loop failed commit")
        } else {
            Issue.record("cx-loop has a witness with a contrast")
        }
    }

    @Test func solvingStartWithoutContrast() throws {
        // cx-still from +x: trivial, 0 turns, no contrast, because +y and −z both still solve.
        let still: Level = try ReplayLevels.still()
        let start: PhotonSetting = ReplayLevels.stillSolvingStart()
        let result: PhotonSolverResult = try Solver.solve(still, start: start)
        guard case .trivial(let found) = result else {
            Issue.record("cx-still from its solving start must be trivial, got \(result)")
            return
        }
        #expect(found.moves.isEmpty)
        #expect(found.target == start)
        #expect(found.contrast == nil)
        let puzzle: Puzzle = Puzzle(level: still)
        var checked: Int = 0
        for move in puzzle.moves(in: found.target) {
            guard let next = puzzle.apply(move, to: found.target) else { continue }
            #expect(Field.physicalJudge(still, next) == .solved, "\(move) still solves")
            checked += 1
        }
        #expect(checked == 2)
        // Verification always starts from the level's start (−x), three turns away: no turns cannot reach it.
        #expect(!Replay.verify(still, witness: found))
    }

    // MARK: - Witness checks (T-R03G1702-005, FR-R03G1702-009)

    @Test func everyWitnessWithinBudgetVerifies() throws {
        var verified: Int = 0
        var witnesses: Int = 0
        for level in try ReplayLevels.small() {
            guard let found = try Self.witness(level) else { continue }
            witnesses += 1
            let expected: Bool = found.moveCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            let reached: PhotonSetting? = PuzzleReplay.replayed(Puzzle(level: level), moves: found.moves,
                                                                from: level.startSetting)
            #expect(reached == found.target, "\(level.id): the turns reach the target")
            #expect(Puzzle(level: level).isBoard(found.target), "\(level.id): the target is a board")
            #expect(Replay.turnCount(from: level.startSetting, to: found.target) == found.moveCount,
                    "\(level.id): the ring distance sum")
            #expect(ReplayLevels.bruteMinCost(level) == found.moveCount, "\(level.id): the brute-force fewest moves")
        }
        // 24 witnesses: all but cx-tight (3 > 2) and cx-flag (flagged) fit.
        #expect(witnesses == 24)
        #expect(verified == 22)
    }

    @Test func tamperedWitnessesDoNotVerify() throws {
        var tampered: Int = 0
        for level in try ReplayLevels.small() {
            guard let found = try Self.witness(level), !found.moves.isEmpty,
                  Replay.verify(level, witness: found) else { continue }
            var dropped: [DialTurn] = found.moves
            dropped.removeLast()
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: found.target, moves: dropped)),
                    "\(level.id): one turn dropped")
            guard let prism = level.turnablePrisms.first else { continue }
            var target: PhotonSetting = found.target
            target.directions[prism] = (target.directions[prism] + 1) % 6
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: target, moves: found.moves)),
                    "\(level.id): target off by one direction step")
            tampered += 1
        }
        #expect(tampered == 22)
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() throws {
        // cx-tight: budget 2; the witness needs 3 turns (p0 +1 three times, from +y to −y).
        let tight: Level = try ReplayLevels.tight()
        guard let found = try Self.witness(tight) else {
            Issue.record("cx-tight is solvable")
            return
        }
        #expect(tight.budget == 2)
        #expect(found.moveCount == 3)
        #expect(found.moves == F.turns([0, 0, 0], [1, 1, 1]))
        #expect(found.target == PhotonSetting(directions: [4]))
        #expect(!found.contradictsFlag)
        #expect(!Replay.verify(tight, witness: found), "over budget")
        let reached: PhotonSetting? = PuzzleReplay.replayed(Puzzle(level: tight), moves: found.moves,
                                                            from: tight.startSetting)
        #expect(reached == found.target, "the puzzle check still holds")
        var play: Play = Play(level: tight)
        var reasons: [Reason] = []
        for action in Replay.actions(for: found, in: tight) {
            if case .failure(let rejection) = play.apply(action) { reasons.append(rejection.reason) }
        }
        let expectedReasons: [Reason] = [.budgetExhausted]
        #expect(reasons == expectedReasons, "refusals")
        #expect(play.moves == 2)
        #expect(play.outcome != .solved, "not solved")
    }

    @Test func impossibleMarkedLevelDoesNotVerify() throws {
        let stop: Level = try F.cxStop()
        guard let plain = try Self.witness(stop) else {
            Issue.record("cx-stop is solvable")
            return
        }
        #expect(Replay.verify(stop, witness: plain))
        #expect(!plain.contradictsFlag)
        let flagged: Level = try ReplayLevels.flag()
        guard let found = try Self.witness(flagged) else {
            Issue.record("cx-flag is physically solvable")
            return
        }
        #expect(flagged.certifiedImpossible)
        #expect(found.contradictsFlag)
        #expect(found.moves == F.turns([0, 0, 0], [1, 1, 1]), "p0 +1 three times")
        #expect(found.target == PhotonSetting(directions: [4]))
        #expect(found.moveCount <= flagged.budget)
        #expect(!Replay.verify(flagged, witness: found))
        var play: Play = Play(level: flagged)
        var refused: Int = 0
        for action in Replay.actions(for: found, in: flagged) {
            if case .failure = play.apply(action) { refused += 1 }
        }
        #expect(refused == 0)
        #expect(play.outcome == .impossible)
        #expect(play.setting == found.target)
    }

    @Test func actionListIsAsStated() throws {
        let level: Level = try F.fxSmall()
        let short: PhotonWitness = Self.handWitness(target: F.fxSolution, moves: F.fxWitness)
        let expected: [Action] = [
            .turn(prism: "p0", direction: -1, tick: 1), .turn(prism: "p0", direction: -1, tick: 2),
            .turn(prism: "p1", direction: 1, tick: 3), .turn(prism: "p1", direction: 1, tick: 4),
            .turn(prism: "p2", direction: -1, tick: 5), .commit(tick: 6),
        ]
        #expect(Replay.actions(for: short, in: level) == expected)
        #expect(Replay.verify(level, witness: short))
        if let found = try Self.witness(level) {
            #expect(Replay.actions(for: found, in: level) == expected, "the solver's witness (acceptance scenario)")
            #expect(Replay.verify(level, witness: found))
        } else {
            Issue.record("fx-small is solvable")
        }
        // Seven turns (p0 +1 then −1 added) where five suffice: refused by the count, though the play solves within
        // the budget of 10.
        var around: [DialTurn] = F.fxWitness
        around.append(contentsOf: F.turns([0, 0], [1, -1]))
        let long: PhotonWitness = Self.handWitness(target: F.fxSolution, moves: around)
        #expect(long.moveCount == 7)
        #expect(!Replay.verify(level, witness: long))
        var play: Play = Play(level: level)
        for action in Replay.actions(for: long, in: level) { _ = play.apply(action) }
        #expect(play.outcome == .solved)
        // No turns: only a commit, of a start that does not solve.
        let none: PhotonWitness = Self.handWitness(target: level.startSetting, moves: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: none, in: level) == commitOnly)
        #expect(!Replay.verify(level, witness: none))
        // Targets that are not boards: a direction of 11, a direction of −1, the pinned prism 3 moved, a prism
        // missing, a prism too many, a direction of 6.
        let offRing: PhotonSetting = PhotonSetting(directions: [1, 2, 11, 3])
        let negative: PhotonSetting = PhotonSetting(directions: [1, 2, -1, 3])
        let movedPin: PhotonSetting = PhotonSetting(directions: [1, 2, 5, 4])
        let missing: PhotonSetting = PhotonSetting(directions: [1, 2, 5])
        let extra: PhotonSetting = PhotonSetting(directions: [1, 2, 5, 3, 0])
        let sixth: PhotonSetting = PhotonSetting(directions: [1, 2, 6, 3])
        for target in [offRing, negative, movedPin, missing, extra, sixth] {
            #expect(!Replay.verify(level, witness: Self.handWitness(target: target, moves: F.fxWitness)),
                    "\(target.line) is not a board")
        }
        // A control past the last prism has no prism id: left out of the actions, its tick unused.
        if let outside = Self.turn(4, 1) {
            #expect(Replay.action(outside, in: level, tick: 1) == nil)
            let stray: PhotonWitness = Self.handWitness(target: level.startSetting, moves: [outside])
            let strayExpected: [Action] = [.commit(tick: 2)]
            #expect(Replay.actions(for: stray, in: level) == strayExpected)
            #expect(!Replay.verify(level, witness: stray))
        } else {
            Issue.record("control 4 +1 is a dial turn")
        }
    }

    // MARK: - Replay digest (T-R03G1702-007, FR-R03G1702-010)

    /// The plan's 21 actions on r03-g17-fx-small (budget 10; start directions 3, 0, 0, 3; prism 3 pinned; only
    /// 1, 2, 5, 3 solves). Comments give the refusal or the prisms 0, 1, 2 and moves after.
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.undo(tick: 0))                                  // 1: refused: nothingToUndo
        s.append(.redo(tick: 0))                                  // 2: refused: nothingToRedo
        s.append(.turn(prism: "p3", direction: 1, tick: 1))       // 3: refused: pinnedPrism
        s.append(.turn(prism: "p4", direction: 1, tick: 1))       // 4: refused: unknownPrism (4 prisms)
        s.append(.turn(prism: "p0", direction: 2, tick: 1))       // 5: refused: badDirection
        s.append(.turn(prism: "p0", direction: 1, tick: 1))       // 6: 4 0 0; 1 move
        s.append(.turn(prism: "p1", direction: 1, tick: 1))       // 7: refused: staleTick
        s.append(.commit(tick: 2))                                // 8: failedCommit unripe:1:0:0, play open
        s.append(.turn(prism: "p0", direction: -1, tick: 3))      // 9: 3 0 0; 2
        s.append(.turn(prism: "p0", direction: -1, tick: 4))      // 10: 2 0 0; 3
        s.append(.turn(prism: "p0", direction: -1, tick: 5))      // 11: 1 0 0; 4
        s.append(.turn(prism: "p1", direction: 1, tick: 6))       // 12: 1 1 0; 5
        s.append(.turn(prism: "p1", direction: 1, tick: 7))       // 13: 1 2 0; 6
        s.append(.turn(prism: "p2", direction: -1, tick: 8))      // 14: 1 2 5 (the solution); 7
        s.append(.turn(prism: "p1", direction: 1, tick: 9))       // 15: 1 3 5; 8
        s.append(.turn(prism: "p1", direction: -1, tick: 10))     // 16: 1 2 5; 9
        s.append(.turn(prism: "p1", direction: 1, tick: 11))      // 17: 1 3 5; 10
        s.append(.turn(prism: "p1", direction: -1, tick: 12))     // 18: refused: budgetExhausted
        s.append(.undo(tick: 13))                                 // 19: 1 2 5; 9
        s.append(.commit(tick: 14))                               // 20: solved
        s.append(.turn(prism: "p0", direction: 1, tick: 15))      // 21: refused: levelEnded
        return s
    }

    /// The plan's expected kind of each action of ``script()``: `accepted`, `failedCommit`, `solved`, or the
    /// refusal reason's raw value.
    static let expectedKinds: [String] = [
        "nothingToUndo", "nothingToRedo", "pinnedPrism", "unknownPrism", "badDirection", "accepted", "staleTick",
        "failedCommit", "accepted", "accepted", "accepted", "accepted", "accepted", "accepted", "accepted",
        "accepted", "accepted", "budgetExhausted", "accepted", "solved", "levelEnded",
    ]

    /// After each action of ``script()`` (the plan's table): prism 0's direction (prism 3 stays 3, −x).
    static let expectedPrism0: [Int] = [3, 3, 3, 3, 3, 4, 4, 4, 3, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
    /// After each action: prism 1's direction.
    static let expectedPrism1: [Int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 2, 3, 2, 3, 3, 2, 2, 2]
    /// After each action: prism 2's direction.
    static let expectedPrism2: [Int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 5, 5, 5, 5, 5, 5, 5, 5]
    /// After each action: the moves spent.
    static let expectedMoves: [Int] = [0, 0, 0, 0, 0, 1, 1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 10, 9, 9, 9]
    /// The actions of ``script()`` (1-based) that are refused, so their fingerprint repeats the one before.
    static let refusedActions: Set<Int> = [1, 2, 3, 4, 5, 7, 18, 21]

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
        #expect(actions.count == 21)
        #expect(Self.expectedKinds.count == 21)
        var play: Play = Play(level: level)
        var kinds: [String] = []
        for index in 0..<actions.count {
            let result: Result<Play.Outcome, ActionRejected> = play.apply(actions[index])
            kinds.append(Self.kind(result))
            let expected: PhotonSetting = PhotonSetting(directions: [
                Self.expectedPrism0[index], Self.expectedPrism1[index], Self.expectedPrism2[index], 3,
            ])
            #expect(play.setting == expected, "setting after action \(index + 1)")
            #expect(play.moves == Self.expectedMoves[index], "moves after action \(index + 1)")
            if index == 7 {
                let judged: PhotonJudgement = .unripe(dark: [1], bruised: [0], lost: [0])
                #expect(Field.physicalJudge(level, play.setting) == judged)
                #expect(play.outcome == .failedCommit(judged), "the first commit fails, play open")
                #expect(play.outcome.canonicalText == "failedCommit:unripe:1:0:0")
                #expect(!play.outcome.hasEnded)
            }
            if index == 13 {
                #expect(play.setting == F.fxSolution, "the solving setting after action 14")
            }
            if index == 18 {
                #expect(play.setting == F.fxSolution, "undo returns to the solving setting")
            }
        }
        #expect(kinds == Self.expectedKinds)
        // All eight refusal reasons of the play appear, each exactly once.
        var reasons: Set<String> = []
        for reason in Reason.allCases { reasons.insert(reason.rawValue) }
        #expect(reasons.count == 8)
        for reason in reasons {
            var seen: Int = 0
            for found in kinds where found == reason { seen += 1 }
            #expect(seen == 1, "\(reason) once")
        }
        #expect(play.setting == F.fxSolution)
        #expect(play.moves == 9)
        #expect(play.outcome == .solved)
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try F.fxSmall()
        let hash: String = Replay.digest(level, actions: Self.script())
        #expect(hash.count == 64)
        if Self.pinnedDigest == "RECORD" { print("RECORD PhotonOrchardReplayTests replay digest: \(hash)") }
        F.checkPin("replay digest", hash, Self.pinnedDigest)
    }

    @Test func digestEqualsTheChainOfCollectedFingerprints() throws {
        let level: Level = try F.fxSmall()
        let actions: [Action] = Self.script()
        let value: String = Replay.digest(level, actions: actions)
        let lines: [String] = Self.fingerprints(level, actions: actions)
        #expect(lines.count == 22)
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
        for k in 1...21 {
            if Self.refusedActions.contains(k) {
                #expect(lines[k] == lines[k - 1], "action \(k) refused")
            } else {
                #expect(lines[k] != lines[k - 1], "action \(k) accepted")
            }
        }
        // The undo (action 19) restores the snapshot before action 17: the solving setting with 9 moves, exactly the
        // state after action 16.
        #expect(lines[19] == lines[16], "undo restores the fingerprint after action 16 exactly")
        #expect(lines[16] != lines[14], "same setting, more moves spent")
        #expect(lines[20] != lines[19], "the solving commit")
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
        // Action 6 with −1: prism 0 turns 3 → 2 instead of 3 → 4, so the setting after action 14 is 5, 2, 5, which
        // does not solve; the commit of action 20 fails and action 21 is then accepted (prism 0 at +x).
        var changed: [Action] = actions
        changed[5] = .turn(prism: "p0", direction: -1, tick: 1)
        let changedDigest: String = Replay.digest(level, actions: changed)
        #expect(changedDigest != first)
        var changedPlay: Play = Play(level: level)
        for action in changed { _ = changedPlay.apply(action) }
        #expect(changedPlay.outcome != .solved, "the changed play does not solve")
        let changedSetting: PhotonSetting = PhotonSetting(directions: [0, 2, 5, 3])
        #expect(changedPlay.setting == changedSetting)
        #expect(changedPlay.moves == 10)
    }

    // MARK: - Shared pipeline (T-R03G1702-007, FR-R03G1702-012, SC-R03G1702-007)

    @Test func certifyAgreesWithWitnesses() throws {
        var certified: Int = 0
        var uniqueLevels: Int = 0
        for level in try ReplayLevels.small() {
            guard !level.certifiedImpossible, let found = try Self.witness(level), found.isUnique,
                  found.moveCount >= 1 else { continue }
            uniqueLevels += 1
            let rules: Puzzle = Puzzle(level: level)
            let branching: Int = max(1, 2 * level.turnablePrisms.count)
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: found.moveCount,
                                                            maxBranching: branching, nodeBudget: 1_000_000)
            let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                rulesID: rules.rulesID, start: level.startSetting, solution: found.moves, budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(stored, rules: rules)
            #expect(certificate.verdict == .valid, "\(level.id): verdict")
            #expect(certificate.shortest == found.moveCount, "\(level.id): shortest")
            #expect(ReplayLevels.bfsMoves(level) == found.moveCount, "\(level.id): breadth-first move count")
            if certificate.verdict == .valid && certificate.shortest == found.moveCount { certified += 1 }
        }
        // fx-small, cx-stop, cx-loop, line, line-long, cx-tight and sf-01, 02, 03, 06, 09, 10, 13, 18, 19 (cx-flag is
        // flagged; the model's other solvable levels have several solutions).
        #expect(certified == uniqueLevels, "every small unique level")
        #expect(uniqueLevels == 15)
        #expect(certified >= 5)
    }

    @Test func pipelinePartsCarryTurnsCountAndWork() throws {
        var checked: Int = 0
        for level in try ReplayLevels.small() {
            guard let found = try Self.witness(level) else { continue }
            let parts: (solution: [DialTurn], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.moves, "\(level.id): solution")
            #expect(parts.shortest == found.moveCount, "\(level.id): shortest")
            #expect(parts.shortest == found.moves.count, "\(level.id): shortest is the turn count")
            #expect(parts.explored == found.work, "\(level.id): explored")
            checked += 1
        }
        #expect(checked == 24)
        // fx-small: 5 turns, work 19 (spec §Model predictions).
        if let small = try Self.witness(try F.fxSmall()) {
            let parts: (solution: [DialTurn], shortest: Int, explored: Int) = Replay.pipelineParts(small)
            #expect(parts.solution == F.fxWitness)
            #expect(parts.shortest == 5)
            #expect(parts.explored == 19)
        } else {
            Issue.record("fx-small is solvable")
        }
    }
}
