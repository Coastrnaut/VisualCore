// ColorVaultsReplayTests — feature R03-G16-02 T-R03G1602-005 and T-R03G1602-007 (agent B) (User Stories 3, 4 and 5;
// FR-R03G1602-009, 010, 012; SC-R03G1602-004, 005, 006, 007; research S5, S7; contracts/color-vaults-solver.md). The
// public checks of Color Vaults' solver output, the replay digest and the shared pipeline:
// - Certificates: every certificate of the small levels (`VaultSolverFixtures.small()`: the ten R03-G16-01 fixtures,
//   r03-g16-cx-clash included, then cx-flag, cx-still and the 20 seeded sf-* levels; 32 levels) is accepted by
//   `verifyCertificate`, which returns the solver suite's brute-force count and the independent model's count (spec
//   §Model predictions, research S7): 18 unique, 9 with several solutions (twin 9), 5 unsolvable (cx-clash with 12
//   entries, 11 astray and 1 clash). Refused: wrong domain sizes (11, 13, one size too many, one too few, another
//   level's certificate), a dead end that does not violate its constraint (a listed solution turned into a dead end
//   under every constraint number −1 … 3), a gap (one entry dropped), an overlap, a missing last entry and a listed
//   solution that does not solve.
// - Contrast: every reported contrast is listed by `moves(in:)`, accepted by `apply`, does not solve, and its reason
//   equals `physicalJudge` of its setting; where witness turns + 1 ≤ budget and the level is not
//   `certifiedImpossible`, the witness actions, the contrast as one action and a commit give exactly
//   `failedCommit(reason)` (27 contrasts, 21 such levels). fx-small: g2 +1 "unmatched:2::"; cx-still: g1 −1
//   "unmatched::1:" (g1 +1 at the target still solves and is skipped); quad: g1 +1 "unmatched:2::".
// - Witness checks: `verify` is true for every witness within budget (25 of 27); false for a dropped turn, a target off
//   by one shift step, a witness needing more turns than the budget (deep: 9 > 8) and a `certifiedImpossible` level
//   (cx-flag); false for seven turns where five suffice, though the play solves; false for targets that are not
//   boards. `actions(for:in:)` gives the stated list and leaves out a control of no gate.
// - Replay digest: the plan's 21-action list on r03-g16-fx-small has a pinned digest (RECORD rule) and each action's
//   accept or refusal kind, gate shifts and move count equal the plan's table; the digest equals
//   `FingerprintChain.digest` of the fingerprints collected here; one changed action (action 6 with −1) changes it.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness turns (minLength 1, maxLength = turn
//   count, branching 2 per turnable gate, nodeBudget 1,000,000) gives `valid` with shortest equal to the turn count on
//   every small unique level not flagged impossible (17, at least 5); `pipelineParts` gives (turns, turn count, work).
//
// Pinning rule (tasks.md): while `pinnedDigest` is "RECORD" the digest test prints the computed digest and records an
// issue (`VaultFixtures.checkPin`, the line "ColorVaultsCoreTests pin replay digest: …"); the lead pins the value after
// two agreeing host runs.
//
// No level is defined here. The model levels, the seeded levels and the brute force are the solver suite's
// (`VaultSolverFixtures`, written in parallel by agent A); every use goes through `ReplayLevels` below, the one place
// to reconcile. No brute force and no turn builder of its own: turns come from `VaultFixtures.turns`.
// VaultSolverFixtures members used (per the lead's brief):
//   - `cxFlag()`, `cxStill()` throws(ColorVaultsError) -> ColorVaultsLevel
//   - `small()` throws(ColorVaultsError) -> [ColorVaultsLevel]
//   - `brute(_:start:)` -> VaultBrute (`solutions: [[Int]]`), the solving settings judged by `physicalJudge` only
// Explicit types, plain loops; no mutating call inside an expectation.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorVaultsCore

/// The solver suite's levels and brute force used here; the only place that names `VaultSolverFixtures`.
private enum ReplayLevels {
    /// r03-g16-cx-flag: cx-shade's data marked `certifiedImpossible`; physically solvable in 5 turns.
    static func flag() throws -> ColorVaultsLevel { try VaultSolverFixtures.cxFlag() }
    /// r03-g16-cx-still: 6 of 12 settings solve; the contrast skips a turn that still solves.
    static func still() throws -> ColorVaultsLevel { try VaultSolverFixtures.cxStill() }
    /// The small levels: the ten R03-G16-01 fixtures, cx-flag, cx-still and r03-g16-sf-01 … 20.
    static func small() throws -> [ColorVaultsLevel] { try VaultSolverFixtures.small() }
    /// The brute-force number of solving settings of `level` (physical judgement only).
    static func bruteCount(_ level: ColorVaultsLevel) -> Int {
        VaultSolverFixtures.brute(level).solutions.count
    }
}

@Suite struct ColorVaultsReplayTests {
    typealias Level = ColorVaultsLevel
    typealias Field = ColorVaultsField
    typealias Puzzle = ColorVaultsPuzzle
    typealias Play = ColorVaultsPlay
    typealias Action = ColorVaultsAction
    typealias Reason = ActionRejected.Reason
    typealias Replay = ColorVaultsReplay
    typealias Solver = ColorVaultsSolver
    typealias F = VaultFixtures

    /// The pinned digest of ``script()`` on r03-g16-fx-small, pinned by the lead from two agreeing host
    /// runs (T-R03G1602-007); the simulators must reproduce it.
    static let pinnedDigest: String = "2f71f3ff527324a90b925c5a898a0fce50ff4789351394d5970635476a7dc889"

    /// The solution counts of the independent model (spec §Model predictions and §Counterexamples, research S7), by
    /// id.
    static let modelCounts: [String: Int] = [
        "r03-g16-fx-small": 1, "r03-g16-cx-clash": 0, "r03-g16-cx-shade": 1, "r03-g16-cx-nest": 1,
        "r03-g16-duo": 1, "r03-g16-dozen": 1, "r03-g16-quad": 3, "r03-g16-deep": 1, "r03-g16-twin": 9,
        "r03-g16-fan": 1, "r03-g16-cx-flag": 1, "r03-g16-cx-still": 6,
        "r03-g16-sf-01": 1, "r03-g16-sf-02": 1, "r03-g16-sf-03": 50, "r03-g16-sf-04": 0, "r03-g16-sf-05": 1,
        "r03-g16-sf-06": 1, "r03-g16-sf-07": 1, "r03-g16-sf-08": 0, "r03-g16-sf-09": 1, "r03-g16-sf-10": 1,
        "r03-g16-sf-11": 6, "r03-g16-sf-12": 0, "r03-g16-sf-13": 1, "r03-g16-sf-14": 5, "r03-g16-sf-15": 9,
        "r03-g16-sf-16": 1, "r03-g16-sf-17": 44, "r03-g16-sf-18": 10, "r03-g16-sf-19": 1, "r03-g16-sf-20": 0,
    ]

    // MARK: - Helpers

    /// The dial turn of `control` by `direction` (`VaultFixtures.turns`); nil for a direction other than ±1.
    static func turn(_ control: Int, _ direction: Int) -> DialTurn? {
        F.turns([control], [direction]).first
    }

    /// The domain sizes of `level`, written out here: 12 per turnable gate.
    static func sizes(_ level: Level) -> [Int] {
        Array(repeating: 12, count: level.turnableGates.count)
    }

    /// The solver's witness (solved or trivial, else nil) and certificate (of the witness or an unsolvable result).
    static func outcome(_ level: Level) throws -> (witness: VaultWitness?, certificate: ProductRefutation?) {
        let result: VaultSolverResult = try Solver.solve(level)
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
    static func witness(_ level: Level) throws -> VaultWitness? {
        try outcome(level).witness
    }

    /// The solver's certificate of `level`, or nil.
    static func certificate(_ level: Level) throws -> ProductRefutation? {
        try outcome(level).certificate
    }

    /// `witness` with its target and moves replaced, every other field kept.
    static func rebuilt(_ witness: VaultWitness, target: VaultSetting, moves: [DialTurn]) -> VaultWitness {
        VaultWitness(target: target, moves: moves, changedEntries: witness.changedEntries,
                     solutionCount: witness.solutionCount, work: witness.work, contrast: witness.contrast,
                     certificate: witness.certificate, contradictsFlag: witness.contradictsFlag)
    }

    /// A hand-made witness of `moves` to `target` (no contrast, no certificate).
    static func handWitness(target: VaultSetting, moves: [DialTurn]) -> VaultWitness {
        VaultWitness(target: target, moves: moves, changedEntries: 0, solutionCount: 1, work: 1, contrast: nil,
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
    /// on a fresh play of `level`; returns the play, the number of refused actions and whether `extra` had a gate id.
    static func playWithContrast(_ level: Level, _ found: VaultWitness,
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

    // MARK: - Certificates (T-R03G1602-005, SC-R03G1602-004)

    @Test func certificatesProveTheBruteForceAndModelCounts() throws {
        var checked: Int = 0
        var unique: Int = 0
        var multiple: Int = 0
        var none: Int = 0
        for level in try ReplayLevels.small() {
            let found: (witness: VaultWitness?, certificate: ProductRefutation?) = try Self.outcome(level)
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
        // Ten R03-G16-01 fixtures, cx-flag, cx-still and 20 seeded levels (the model: 18 unique, 9 several, 5 none).
        #expect(checked == 32)
        #expect(unique == 18)
        #expect(multiple == 9)
        #expect(none == 5)
    }

    @Test func uniqueSeveralAndImpossibleLevelsAreProven() throws {
        // fx-small: unique; 34 entries (33 astray dead ends and the solution gates 2, 3, 4 = 3, 8, 8).
        let fx: Level = try F.fxSmall()
        if let small = try Self.certificate(fx) {
            let proven: Int = try Replay.verifyCertificate(fx, small)
            #expect(proven == 1, "fx-small: unique")
            let expected: [[Int]] = [[3, 8, 8]]
            #expect(small.solutions == expected, "fx-small: the solution")
            let smallSizes: [Int] = [12, 12, 12]
            #expect(small.domainSizes == smallSizes)
            #expect(small.entries.count == 34, "fx-small: entries")
            let split: [Int] = [33, 0, 0]
            #expect(Self.deadEndSplit(small) == split, "fx-small: dead ends by constraint")
        } else {
            Issue.record("fx-small: no certificate")
        }
        // twin: 9 solutions (gate 2 shift 5, gate 3 any shift but 0, 2 and 5); 23 entries.
        let twin: Level = try F.twin()
        if let several = try Self.certificate(twin) {
            let proven: Int = try Replay.verifyCertificate(twin, several)
            #expect(proven == 9, "twin: 9 solutions")
            #expect(several.entries.count == 23, "twin: entries")
            let split: [Int] = [11, 0, 3]
            #expect(Self.deadEndSplit(several) == split, "twin: dead ends by constraint")
            for listed in several.solutions {
                #expect(listed.count == 2 && listed[0] == 5, "twin: \(listed) has gate 2 at shift 5")
            }
        } else {
            Issue.record("twin: no certificate")
        }
        // cx-clash: the honest impossible fixture is unsolvable, never a witness; 12 entries (11 astray, 1 clash).
        let clash: Level = try F.cxClash()
        #expect(clash.certifiedImpossible, "cx-clash carries the flag")
        let result: VaultSolverResult = try Solver.solve(clash)
        if case .unsolvable(let work, let certificate?) = result {
            #expect(work == 13, "cx-clash: work")
            #expect(certificate.entries.count == 12, "cx-clash: entries")
            #expect(certificate.solutions.isEmpty, "cx-clash: no listed solution")
            let split: [Int] = [11, 0, 1]
            #expect(Self.deadEndSplit(certificate) == split, "cx-clash: dead ends by constraint")
            let proven: Int = try Replay.verifyCertificate(clash, certificate)
            #expect(proven == 0, "cx-clash: proven unsolvable")
        } else {
            Issue.record("cx-clash must be unsolvable with a certificate, got \(result)")
        }
    }

    @Test func wrongDomainSizesAreRefused() throws {
        let small: Level = try F.fxSmall()
        guard let certificate = try Self.certificate(small) else {
            Issue.record("no certificate")
            return
        }
        // A ring of 11, a ring of 13, one size too many, one size too few.
        let wrong: [[Int]] = [[11, 12, 12], [12, 13, 12], [12, 12, 12, 12], [12, 12]]
        for sizes in wrong {
            let changed: ProductRefutation = ProductRefutation(domainSizes: sizes, entries: certificate.entries)
            let error: RefutationError? = Self.refusal(small, changed)
            if case .size = error {} else {
                Issue.record("\(sizes): expected a size refusal, got \(String(describing: error))")
            }
            #expect(error?.reasonCode == "vc.refutation.size", "\(sizes)")
        }
        // Another level's certificate (cx-clash: one gate).
        if let other = try Self.certificate(try F.cxClash()) {
            if case .size = Self.refusal(small, other) {} else { Issue.record("expected a size refusal (cx-clash)") }
        } else {
            Issue.record("cx-clash: no certificate")
        }
    }

    @Test func deadEndThatDoesNotViolateIsRefused() throws {
        var tampered: Int = 0
        for level in [try F.fxSmall(), try F.twin(), try F.quad()] {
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
        for level in [try F.fxSmall(), try F.cxClash(), try F.twin()] {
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
        for level in [try F.fxSmall(), try F.cxClash(), try F.twin()] {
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

    // MARK: - Contrast (T-R03G1602-005, SC-R03G1602-005)

    @Test func contrastIsAFailingTurnWithThePhysicalReason() throws {
        var contrasts: Int = 0
        var failed: Int = 0
        for level in try ReplayLevels.small() {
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
            let judged: VaultJudgement = Field.physicalJudge(level, moved)
            #expect(judged != .solved, "\(level.id): the contrast does not solve")
            #expect(judged == contrast.reason, "\(level.id): reason of the physical judgement")
            contrasts += 1
            let played: (play: Play, refused: Int, named: Bool) = Self.playWithContrast(level, found, contrast.move)
            #expect(played.named, "\(level.id): the contrast has a gate id")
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
        // The model: all 27 witnesses carry a contrast; 21 fit witness + 1 within the budget and are not flagged.
        #expect(contrasts == 27)
        #expect(failed == 21)
    }

    @Test func namedContrasts() throws {
        // fx-small: g2 +1 at the target lights chamber 2 with hue 1 instead of 0.
        let small: Level = try F.fxSmall()
        if let found = try Self.witness(small), let contrast = found.contrast {
            #expect(found.target == F.fxSolution)
            #expect(found.moves == F.fxWitness)
            #expect(contrast.move == Self.turn(2, 1), "fx-small g2 +1")
            let reason: VaultJudgement = .unmatched(astray: [2], leaks: [], clashes: [])
            #expect(contrast.reason == reason)
            #expect(contrast.reason.canonicalText == "unmatched:2::")
            let played: (play: Play, refused: Int, named: Bool) = Self.playWithContrast(small, found, contrast.move)
            #expect(played.refused == 0)
            #expect(played.play.outcome == .failedCommit(reason))
            #expect(played.play.outcome.canonicalText == "failedCommit:unmatched:2::")
            #expect(played.play.moves == 6)
        } else {
            Issue.record("fx-small has a witness with a contrast")
        }
        // cx-still: target shift 0 after g1 +1 twice; g1 +1 (hue 1, absorbed) still solves and is skipped, so the
        // contrast is g1 −1 (hue 11 leaks).
        let still: Level = try ReplayLevels.still()
        if let found = try Self.witness(still), let contrast = found.contrast {
            #expect(found.moves == F.turns([1, 1], [1, 1]), "cx-still g1 +1 twice")
            #expect(found.target == VaultSetting(shifts: [0, 0]), "cx-still target shift 0")
            #expect(contrast.move == Self.turn(1, -1), "cx-still g1 −1")
            let reason: VaultJudgement = .unmatched(astray: [], leaks: [1], clashes: [])
            #expect(contrast.reason == reason)
            #expect(contrast.reason.canonicalText == "unmatched::1:")
            if let up = Self.turn(1, 1), let skipped = Puzzle(level: still).apply(up, to: found.target) {
                #expect(Field.physicalJudge(still, skipped) == .solved, "g1 +1 still solves")
            } else {
                Issue.record("cx-still: g1 +1 applies at the target")
            }
            let played: (play: Play, refused: Int, named: Bool) = Self.playWithContrast(still, found, contrast.move)
            #expect(played.refused == 0)
            #expect(played.play.outcome == .failedCommit(reason), "cx-still failed commit")
        } else {
            Issue.record("cx-still has a witness with a contrast")
        }
        // quad: g1 +1 at the target (gates 1, 2, 4, 5 = 2, 4, 5, 11) sends chamber 2 astray.
        let quad: Level = try F.quad()
        if let found = try Self.witness(quad), let contrast = found.contrast {
            #expect(found.target == VaultSetting(shifts: [0, 2, 4, 0, 5, 11]), "quad target")
            #expect(contrast.move == Self.turn(1, 1), "quad g1 +1")
            let reason: VaultJudgement = .unmatched(astray: [2], leaks: [], clashes: [])
            #expect(contrast.reason == reason)
            #expect(contrast.reason.canonicalText == "unmatched:2::")
            let played: (play: Play, refused: Int, named: Bool) = Self.playWithContrast(quad, found, contrast.move)
            #expect(played.refused == 0)
            #expect(played.play.outcome == .failedCommit(reason), "quad failed commit")
        } else {
            Issue.record("quad has a witness with a contrast")
        }
    }

    // MARK: - Witness checks (T-R03G1602-005, FR-R03G1602-009)

    @Test func everyWitnessWithinBudgetVerifies() throws {
        var verified: Int = 0
        var witnesses: Int = 0
        for level in try ReplayLevels.small() {
            guard let found = try Self.witness(level) else { continue }
            witnesses += 1
            let expected: Bool = found.moveCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            let reached: VaultSetting? = PuzzleReplay.replayed(Puzzle(level: level), moves: found.moves,
                                                               from: level.startSetting)
            #expect(reached == found.target, "\(level.id): the turns reach the target")
            #expect(Puzzle(level: level).isBoard(found.target), "\(level.id): the target is a board")
            #expect(Replay.turnCount(from: level.startSetting, to: found.target) == found.moveCount,
                    "\(level.id): the ring distance sum")
        }
        // 27 witnesses: all but deep (9 > 8) and cx-flag (flagged) fit.
        #expect(witnesses == 27)
        #expect(verified == 25)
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
            guard let gate = level.turnableGates.first else { continue }
            var target: VaultSetting = found.target
            target.shifts[gate] = (target.shifts[gate] + 1) % 12
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: target, moves: found.moves)),
                    "\(level.id): target off by one shift step")
            tampered += 1
        }
        #expect(tampered == 25)
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() throws {
        // deep: budget 8; the witness needs 9 turns (g1 +1 three times, g3 +1 six times).
        let deep: Level = try F.deep()
        guard let found = try Self.witness(deep) else {
            Issue.record("deep is solvable")
            return
        }
        #expect(deep.budget == 8)
        #expect(found.moveCount == 9)
        #expect(found.moves == F.turns([1, 1, 1, 3, 3, 3, 3, 3, 3], [1, 1, 1, 1, 1, 1, 1, 1, 1]))
        #expect(found.target == VaultSetting(shifts: [0, 2, 11, 2]))
        #expect(!Replay.verify(deep, witness: found), "over budget")
        let reached: VaultSetting? = PuzzleReplay.replayed(Puzzle(level: deep), moves: found.moves,
                                                           from: deep.startSetting)
        #expect(reached == found.target, "the puzzle check still holds")
        var play: Play = Play(level: deep)
        var reasons: [Reason] = []
        for action in Replay.actions(for: found, in: deep) {
            if case .failure(let rejection) = play.apply(action) { reasons.append(rejection.reason) }
        }
        let expectedReasons: [Reason] = [.budgetExhausted]
        #expect(reasons == expectedReasons, "refusals")
        #expect(play.moves == 8)
        #expect(play.outcome != .solved, "not solved")
    }

    @Test func impossibleMarkedLevelDoesNotVerify() throws {
        let shade: Level = try F.cxShade()
        guard let plain = try Self.witness(shade) else {
            Issue.record("cx-shade is solvable")
            return
        }
        #expect(Replay.verify(shade, witness: plain))
        let flagged: Level = try ReplayLevels.flag()
        guard let found = try Self.witness(flagged) else {
            Issue.record("cx-flag is physically solvable")
            return
        }
        #expect(flagged.certifiedImpossible)
        #expect(found.contradictsFlag)
        #expect(found.moves == F.turns([1, 1, 1, 1, 1], [-1, -1, -1, -1, -1]), "g1 −1 five times")
        #expect(found.target == F.cxShadeSolution)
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
        let short: VaultWitness = Self.handWitness(target: F.fxSolution, moves: F.fxWitness)
        let expected: [Action] = [
            .turn(gate: "g2", direction: -1, tick: 1), .turn(gate: "g2", direction: -1, tick: 2),
            .turn(gate: "g3", direction: -1, tick: 3), .turn(gate: "g3", direction: -1, tick: 4),
            .turn(gate: "g3", direction: -1, tick: 5), .commit(tick: 6),
        ]
        #expect(Replay.actions(for: short, in: level) == expected)
        #expect(Replay.verify(level, witness: short))
        if let found = try Self.witness(level) {
            #expect(Replay.actions(for: found, in: level) == expected, "the solver's witness (acceptance scenario)")
            #expect(Replay.verify(level, witness: found))
        } else {
            Issue.record("fx-small is solvable")
        }
        // Seven turns (g4 +1 then −1 added) where five suffice: refused by the count, though the play solves within
        // the budget of 10.
        var around: [DialTurn] = F.fxWitness
        around.append(contentsOf: F.turns([4, 4], [1, -1]))
        let long: VaultWitness = Self.handWitness(target: F.fxSolution, moves: around)
        #expect(long.moveCount == 7)
        #expect(!Replay.verify(level, witness: long))
        var play: Play = Play(level: level)
        for action in Replay.actions(for: long, in: level) { _ = play.apply(action) }
        #expect(play.outcome == .solved)
        // No turns: only a commit, of a start that does not solve.
        let none: VaultWitness = Self.handWitness(target: level.startSetting, moves: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: none, in: level) == commitOnly)
        #expect(!Replay.verify(level, witness: none))
        // Targets that are not boards: a shift of 12, a shift of −1, the pinned gate 1 moved, the outer vault at 1,
        // a chamber missing.
        let offRing: VaultSetting = VaultSetting(shifts: [0, 9, 3, 8, 12, 11, 1])
        let negative: VaultSetting = VaultSetting(shifts: [0, 9, -1, 8, 8, 11, 1])
        let movedPin: VaultSetting = VaultSetting(shifts: [0, 10, 3, 8, 8, 11, 1])
        let outer: VaultSetting = VaultSetting(shifts: [1, 9, 3, 8, 8, 11, 1])
        let missing: VaultSetting = VaultSetting(shifts: [0, 9, 3, 8, 8, 11])
        for target in [offRing, negative, movedPin, outer, missing] {
            #expect(!Replay.verify(level, witness: Self.handWitness(target: target, moves: F.fxWitness)),
                    "\(target.line) is not a board")
        }
        // A control past the last chamber has no gate id: left out of the actions, its tick unused.
        if let outside = Self.turn(7, 1) {
            #expect(Replay.action(outside, in: level, tick: 1) == nil)
            let stray: VaultWitness = Self.handWitness(target: level.startSetting, moves: [outside])
            let strayExpected: [Action] = [.commit(tick: 2)]
            #expect(Replay.actions(for: stray, in: level) == strayExpected)
            #expect(!Replay.verify(level, witness: stray))
        } else {
            Issue.record("control 7 +1 is a dial turn")
        }
    }

    // MARK: - Replay digest (T-R03G1602-007, FR-R03G1602-010)

    /// The plan's 21 actions on r03-g16-fx-small (budget 10; start shifts 0, 9, 5, 11, 8, 11, 1; gates 1, 5, 6
    /// pinned; only gates 2, 3, 4 = 3, 8, 8 solve). Comments give the refusal or the gates 2, 3, 4 and moves after.
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.undo(tick: 0))                                  // 1: refused: nothingToUndo
        s.append(.redo(tick: 0))                                  // 2: refused: nothingToRedo
        s.append(.turn(gate: "g1", direction: 1, tick: 1))        // 3: refused: pinnedGate
        s.append(.turn(gate: "g7", direction: 1, tick: 1))        // 4: refused: unknownGate (7 chambers)
        s.append(.turn(gate: "g2", direction: 2, tick: 1))        // 5: refused: badDirection
        s.append(.turn(gate: "g2", direction: 1, tick: 1))        // 6: 6 11 8; 1 move
        s.append(.turn(gate: "g3", direction: 1, tick: 1))        // 7: refused: staleTick
        s.append(.commit(tick: 2))                                // 8: failedCommit unmatched:2,3,4,6:5:, play open
        s.append(.turn(gate: "g2", direction: -1, tick: 3))       // 9: 5 11 8; 2
        s.append(.turn(gate: "g2", direction: -1, tick: 4))       // 10: 4 11 8; 3
        s.append(.turn(gate: "g2", direction: -1, tick: 5))       // 11: 3 11 8; 4
        s.append(.turn(gate: "g3", direction: -1, tick: 6))       // 12: 3 10 8; 5
        s.append(.turn(gate: "g3", direction: -1, tick: 7))       // 13: 3 9 8; 6
        s.append(.turn(gate: "g3", direction: -1, tick: 8))       // 14: 3 8 8 (the solution); 7
        s.append(.turn(gate: "g4", direction: 1, tick: 9))        // 15: 3 8 9; 8
        s.append(.turn(gate: "g4", direction: -1, tick: 10))      // 16: 3 8 8; 9
        s.append(.turn(gate: "g4", direction: 1, tick: 11))       // 17: 3 8 9; 10
        s.append(.turn(gate: "g4", direction: -1, tick: 12))      // 18: refused: budgetExhausted
        s.append(.undo(tick: 13))                                 // 19: 3 8 8; 9
        s.append(.commit(tick: 14))                               // 20: solved
        s.append(.turn(gate: "g2", direction: 1, tick: 15))       // 21: refused: levelEnded
        return s
    }

    /// The plan's expected kind of each action of ``script()``: `accepted`, `failedCommit`, `solved`, or the
    /// refusal reason's raw value.
    static let expectedKinds: [String] = [
        "nothingToUndo", "nothingToRedo", "pinnedGate", "unknownGate", "badDirection", "accepted", "staleTick",
        "failedCommit", "accepted", "accepted", "accepted", "accepted", "accepted", "accepted", "accepted",
        "accepted", "accepted", "budgetExhausted", "accepted", "solved", "levelEnded",
    ]

    /// After each action of ``script()`` (the plan's table): gate 2's shift (gates 1, 5, 6 stay 9, 11, 1).
    static let expectedGate2: [Int] = [5, 5, 5, 5, 5, 6, 6, 6, 5, 4, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3]
    /// After each action: gate 3's shift.
    static let expectedGate3: [Int] = [11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 10, 9, 8, 8, 8, 8, 8, 8, 8, 8]
    /// After each action: gate 4's shift.
    static let expectedGate4: [Int] = [8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 9, 8, 9, 9, 8, 8, 8]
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
            let expected: VaultSetting = VaultSetting(shifts: [
                0, 9, Self.expectedGate2[index], Self.expectedGate3[index], Self.expectedGate4[index], 11, 1,
            ])
            #expect(play.setting == expected, "setting after action \(index + 1)")
            #expect(play.moves == Self.expectedMoves[index], "moves after action \(index + 1)")
            if index == 7 {
                let judged: VaultJudgement = .unmatched(astray: [2, 3, 4, 6], leaks: [5], clashes: [])
                #expect(Field.physicalJudge(level, play.setting) == judged)
                #expect(play.outcome == .failedCommit(judged), "the first commit fails, play open")
                #expect(play.outcome.canonicalText == "failedCommit:unmatched:2,3,4,6:5:")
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
        // All eight refusal reasons of the play appear.
        var reasons: Set<String> = []
        for reason in Reason.allCases { reasons.insert(reason.rawValue) }
        #expect(reasons.count == 8)
        #expect(reasons.isSubset(of: Set(kinds)))
        #expect(play.setting == F.fxSolution)
        #expect(play.moves == 9)
        #expect(play.outcome == .solved)
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try F.fxSmall()
        let hash: String = Replay.digest(level, actions: Self.script())
        #expect(hash.count == 64)
        if Self.pinnedDigest == "RECORD" { print("RECORD ColorVaultsReplayTests replay digest: \(hash)") }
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
        // Action 6 with −1: gate 2 turns 5 → 4 instead of 5 → 6, so the final setting no longer solves.
        var changed: [Action] = actions
        changed[5] = .turn(gate: "g2", direction: -1, tick: 1)
        let changedDigest: String = Replay.digest(level, actions: changed)
        #expect(changedDigest != first)
        var changedPlay: Play = Play(level: level)
        for action in changed { _ = changedPlay.apply(action) }
        #expect(changedPlay.outcome != .solved, "gate 2 at shift 1 does not solve")
    }

    // MARK: - Shared pipeline (T-R03G1602-007, FR-R03G1602-012, SC-R03G1602-007)

    @Test func certifyAgreesWithWitnesses() throws {
        var certified: Int = 0
        var uniqueLevels: Int = 0
        for level in try ReplayLevels.small() {
            guard !level.certifiedImpossible, let found = try Self.witness(level), found.isUnique,
                  found.moveCount >= 1 else { continue }
            uniqueLevels += 1
            let rules: Puzzle = Puzzle(level: level)
            let branching: Int = max(1, 2 * level.turnableGates.count)
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: found.moveCount,
                                                            maxBranching: branching, nodeBudget: 1_000_000)
            let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                rulesID: rules.rulesID, start: level.startSetting, solution: found.moves, budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(stored, rules: rules)
            #expect(certificate.verdict == .valid, "\(level.id): verdict")
            #expect(certificate.shortest == found.moveCount, "\(level.id): shortest")
            if certificate.verdict == .valid && certificate.shortest == found.moveCount { certified += 1 }
        }
        // fx-small, cx-shade, cx-nest, duo, dozen, deep, fan and sf-01, 02, 05, 06, 07, 09, 10, 13, 16, 19 (cx-flag
        // is flagged).
        #expect(certified == uniqueLevels, "every small unique level")
        #expect(uniqueLevels == 17)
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
        #expect(checked == 27)
        // fx-small: 5 turns, work 37 (spec §Model predictions).
        if let small = try Self.witness(try F.fxSmall()) {
            let parts: (solution: [DialTurn], shortest: Int, explored: Int) = Replay.pipelineParts(small)
            #expect(parts.solution == F.fxWitness)
            #expect(parts.shortest == 5)
            #expect(parts.explored == 37)
        } else {
            Issue.record("fx-small is solvable")
        }
    }
}
