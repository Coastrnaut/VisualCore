// WavefrontWeaverReplayTests — feature R03-G18-02 T-R03G1802-005 and T-R03G1802-007 (agent B) (User Stories 3, 4 and
// 5; FR-R03G1802-009, 010, 012; SC-R03G1802-004, 005, 006, 007; spec §Model predictions and §Counterexamples;
// contracts/wavefront-weaver-solver.md). The public checks of Wavefront Weaver's solver output, the replay digest and
// the shared pipeline:
// - Certificates: every certificate of the 33 levels (``ReplayLevels/all()``: the ten R03-G18-01 fixtures, then
//   cx-strand, cx-flag, cx-tight and the 20 seeded sf-* levels; cube and cx-strand included) is accepted by
//   `verifyCertificate`, which returns the solver suite's plain count (on every level of at most 65,536 placements)
//   and the independent model's count (13 unique, 8 with several placements, 12 unsolvable); the entry counts equal
//   the model's. fx-small: [18, 18, 12], 233 entries (25 placement and 207 phase dead ends, the solution 9, 8, 0);
//   cx-strand: stranded with the 3 entries dead end 0 (phase), dead end 1 (rock), solution 2; tall, slab, cube and
//   cx-parity proven 0; duo proven 14. Refused: wrong domain sizes (a domain changed, one too many, one too few,
//   another level's certificate), a dead end that does not violate its constraint (a listed solution turned into a
//   dead end under every constraint number −1 … 3), a gap (one entry dropped), an overlap, a missing last entry and a
//   listed solution that does not weave.
// - Contrast: every reported contrast (20) is the first move `moves(in:)` lists at the target, is accepted by `apply`
//   and its reason equals `physicalJudge` after it (never woven); where witness moves + 1 ≤ budget and the level is not
//   `certifiedImpossible` (18 levels), the witness actions, the contrast as one action and a commit give exactly
//   `failedCommit(reason)`. fx-small: s0 +x "unwoven:0,1,2:"; cx-coherence: s0 +1 "unwoven:0:".
// - Witness checks: `verify` is true for every witness within budget (18 of 20); false for a dropped move, a target one
//   phase off, a witness over the budget (cx-tight: 4 > 3) and a flagged level (cx-flag); false for targets that are
//   not boards and for a move naming no source (empty action list). `actions(for:in:)` gives the stated list.
// - Replay digest: the spec's 23-action list on r03-g18-fx-small has a pinned digest (RECORD rule) and each action's
//   accept or refusal kind, source 1 cell and phase and step count equal the spec's table (9 of the 10 refusal
//   reasons, each once); `anchoredSource` is shown on r03-g18-line (move s0 +x at tick 0 refused, the fingerprint
//   unchanged); the digest equals `FingerprintChain.digest` of the fingerprints collected here; one changed action
//   (action 7 with +x) changes it.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness moves (minLength 1, maxLength = move
//   count, branching 8 per source, nodeBudget 1,000,000) gives `valid` with shortest equal to the move count on every
//   small solvable level with a unique placement that is not flagged (11, at least 5), and the move count equals the
//   plain breadth-first depth of the nearest woven state (`WeaverFixtures.plainDepths`); `pipelineParts` gives
//   (moves, move count, work).
//
// Pinning rule (tasks.md): while `pinnedDigest` is "RECORD" the digest test prints the computed digest and records an
// issue (`WeaverFixtures.checkPin`, the line "WavefrontWeaverCoreTests pin replay digest: …"); the lead pins the value
// after two agreeing host runs.
//
// No level is defined here and no plain enumeration is written here. The counterexamples, the seeded levels and the
// plain placement count are the solver suite's (`WeaveSolverFixtures`, written in parallel by agent A); every use goes
// through `ReplayLevels` below, the one place to reconcile. WeaveSolverFixtures members assumed (per the lead's brief):
//   - `cxStrand()`, `cxFlag()`, `cxTight()` -> WavefrontWeaverLevel (throwing)
//   - `seeded()` -> [WavefrontWeaverLevel] (throwing; r03-g18-sf-01 … 20)
//   - `plainCount(_:)` -> Int, the plain count of legal weaving placements
// Explicit types, plain loops; no mutating call inside an expectation.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import WavefrontWeaverCore

/// The solver suite's levels and plain count used here; the only place that names `WeaveSolverFixtures`.
private enum ReplayLevels {
    typealias Level = WavefrontWeaverLevel

    /// The largest placement space counted by the plain enumeration (spec SC-R03G1802-002).
    static let smallLimit: Int = 65_536

    /// r03-g18-cx-strand: the only weaving placement lies behind a rock; stranded.
    static func strand() throws -> Level { try WeaveSolverFixtures.cxStrand() }
    /// r03-g18-cx-flag: cx-wrap's data marked `certifiedImpossible`; physically solved by s0 −1.
    static func flag() throws -> Level { try WeaveSolverFixtures.cxFlag() }
    /// r03-g18-cx-tight: line's data with budget 3; its 4-turn witness exceeds the budget.
    static func tight() throws -> Level { try WeaveSolverFixtures.cxTight() }

    /// The ten R03-G18-01 fixtures, cx-strand, cx-flag, cx-tight and r03-g18-sf-01 … 20 (33 levels).
    static func all() throws -> [Level] {
        var result: [Level] = try WeaverFixtures.fixtures()
        result.append(try strand())
        result.append(try flag())
        result.append(try tight())
        let seeded: [Level] = try WeaveSolverFixtures.seeded()
        result.append(contentsOf: seeded)
        return result
    }

    /// The plain number of legal weaving placements of `level` (the solver suite's enumeration).
    static func plainCount(_ level: Level) -> Int {
        WeaveSolverFixtures.plainCount(level)
    }

    /// Whether `level` has at most ``smallLimit`` placements (the product of its domain sizes, written out here: the
    /// cell count per movable source, 12 per tunable source).
    static func isSmall(_ level: Level) -> Bool {
        var product: Int = 1
        let cellCount: Int = level.size[0] * level.size[1] * level.size[2]
        for source in 0..<level.sourceCells.count {
            if !level.anchored.contains(source) { product *= cellCount }
            if !level.locked.contains(source) { product *= 12 }
            if product > smallLimit { return false }
        }
        return true
    }
}

@Suite struct WavefrontWeaverReplayTests {
    typealias Level = WavefrontWeaverLevel
    typealias Field = WavefrontWeaverField
    typealias Puzzle = WavefrontWeaverPuzzle
    typealias Play = WavefrontWeaverPlay
    typealias Action = WavefrontWeaverAction
    typealias Reason = ActionRejected.Reason
    typealias Replay = WavefrontWeaverReplay
    typealias Solver = WavefrontWeaverSolver
    typealias F = WeaverFixtures

    /// The pinned digest of ``script()`` on r03-g18-fx-small, pinned by the lead from two agreeing host runs
    /// (T-R03G1802-007); the simulators must reproduce it.
    static let pinnedDigest: String = "42cbc6ae9404d788e46cd22d097b24b2baf91398dc46c8b61719f68da883a3b9"

    /// The weaving placement counts of the independent model (spec §Model predictions and §Counterexamples, research
    /// S7), by id.
    static let modelCounts: [String: Int] = [
        "r03-g18-fx-small": 1, "r03-g18-cx-parity": 0, "r03-g18-cx-coherence": 1, "r03-g18-cx-wrap": 1,
        "r03-g18-line": 1, "r03-g18-tall": 0, "r03-g18-slab": 0, "r03-g18-duo": 14, "r03-g18-cube": 0,
        "r03-g18-line-long": 1, "r03-g18-cx-strand": 1, "r03-g18-cx-flag": 1, "r03-g18-cx-tight": 1,
        "r03-g18-sf-01": 0, "r03-g18-sf-02": 11, "r03-g18-sf-03": 0, "r03-g18-sf-04": 0, "r03-g18-sf-05": 0,
        "r03-g18-sf-06": 0, "r03-g18-sf-07": 12, "r03-g18-sf-08": 0, "r03-g18-sf-09": 0, "r03-g18-sf-10": 0,
        "r03-g18-sf-11": 6, "r03-g18-sf-12": 1, "r03-g18-sf-13": 3, "r03-g18-sf-14": 9, "r03-g18-sf-15": 2,
        "r03-g18-sf-16": 6, "r03-g18-sf-17": 1, "r03-g18-sf-18": 1, "r03-g18-sf-19": 1, "r03-g18-sf-20": 1,
    ]

    /// The certificate entry counts of the independent model, by id.
    static let modelEntries: [String: Int] = [
        "r03-g18-fx-small": 233, "r03-g18-cx-parity": 36, "r03-g18-cx-coherence": 23, "r03-g18-cx-wrap": 12,
        "r03-g18-line": 12, "r03-g18-tall": 4, "r03-g18-slab": 144, "r03-g18-duo": 1_291, "r03-g18-cube": 12,
        "r03-g18-line-long": 12, "r03-g18-cx-strand": 3, "r03-g18-cx-flag": 12, "r03-g18-cx-tight": 12,
        "r03-g18-sf-01": 12, "r03-g18-sf-02": 276, "r03-g18-sf-03": 144, "r03-g18-sf-04": 96, "r03-g18-sf-05": 144,
        "r03-g18-sf-06": 12, "r03-g18-sf-07": 144, "r03-g18-sf-08": 48, "r03-g18-sf-09": 12, "r03-g18-sf-10": 6,
        "r03-g18-sf-11": 96, "r03-g18-sf-12": 23, "r03-g18-sf-13": 72, "r03-g18-sf-14": 108, "r03-g18-sf-15": 4,
        "r03-g18-sf-16": 96, "r03-g18-sf-17": 12, "r03-g18-sf-18": 12, "r03-g18-sf-19": 12, "r03-g18-sf-20": 12,
    ]

    // MARK: - Helpers

    /// The phase turn of `source` by `direction`; nil for a direction other than ±1.
    static func turn(_ source: Int, _ direction: Int) -> WeaveMove? {
        guard let dial = DialTurn(control: source, direction: direction) else { return nil }
        return .turn(dial)
    }

    /// The step of `source` one cell along `axis`.
    static func step(_ source: Int, _ axis: LatticeAxis) -> WeaveMove {
        .move(source: source, axis: axis)
    }

    /// fx-small's witness of the spec: s1 +y, s1 +y, s1 +1, s1 +1.
    static func fxWitness() -> [WeaveMove] {
        var result: [WeaveMove] = [step(1, .plusY), step(1, .plusY)]
        for _ in 0..<2 {
            if let plus = turn(1, 1) { result.append(plus) }
        }
        return result
    }

    /// The solver's result, its witness (solved or trivial, else nil) and its certificate (of the witness, a
    /// stranded or an unsolvable result).
    static func outcome(_ level: Level) throws -> (result: WeaveSolverResult, witness: WeaveWitness?,
                                                    certificate: ProductRefutation?) {
        let result: WeaveSolverResult = try Solver.solve(level)
        switch result {
        case .solved(let found), .trivial(let found):
            return (result: result, witness: found, certificate: found.certificate)
        case .stranded(_, _, _, let certificate):
            return (result: result, witness: nil, certificate: certificate)
        case .unsolvable(_, let certificate):
            return (result: result, witness: nil, certificate: certificate)
        case .undecided:
            return (result: result, witness: nil, certificate: nil)
        }
    }

    /// The solver's witness of `level`, or nil.
    static func witness(_ level: Level) throws -> WeaveWitness? {
        try outcome(level).witness
    }

    /// The solver's certificate of `level`, or nil.
    static func certificate(_ level: Level) throws -> ProductRefutation? {
        try outcome(level).certificate
    }

    /// `witness` with its target and moves replaced, every other field kept.
    static func rebuilt(_ witness: WeaveWitness, target: WeaveState, moves: [WeaveMove]) -> WeaveWitness {
        WeaveWitness(target: target, moves: moves, solutionCount: witness.solutionCount,
                     searchWork: witness.searchWork, states: witness.states, contrast: witness.contrast,
                     certificate: witness.certificate, contradictsFlag: witness.contradictsFlag)
    }

    /// A hand-made witness of `moves` to `target` (no contrast, no certificate).
    static func handWitness(target: WeaveState, moves: [WeaveMove]) -> WeaveWitness {
        WeaveWitness(target: target, moves: moves, solutionCount: 1, searchWork: 1, states: 1, contrast: nil,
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

    /// The index and values of the first listed solution of `certificate`, or nil.
    static func firstSolution(_ certificate: ProductRefutation) -> (index: Int, values: [Int])? {
        for (position, entry) in certificate.entries.enumerated() {
            if case .solution(let found) = entry { return (index: position, values: found) }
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

    /// The witness actions without their commit, then `extra` as one action on tick n + 1 and a commit on n + 2,
    /// played on a fresh play of `level`; returns the play, the number of refused actions and whether `extra` had a
    /// source id.
    static func playWithContrast(_ level: Level, _ found: WeaveWitness,
                                 _ extra: WeaveMove) -> (play: Play, refused: Int, named: Bool) {
        var actions: [Action] = Replay.actions(for: found, in: level)
        if !actions.isEmpty { actions.removeLast() }
        let n: Int = found.moves.count
        var named: Bool = false
        if let contrast = Replay.action(extra, in: level, tick: n + 1) {
            actions.append(contrast)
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

    /// The fewest moves from the start to a woven state by the fixtures' plain breadth-first walk, or nil.
    static func plainShortest(_ level: Level) -> Int? {
        var best: Int?
        for (state, depth) in F.plainDepths(level) where F.plainJudge(level, state) == "woven" {
            if let known = best, known <= depth { continue }
            best = depth
        }
        return best
    }

    // MARK: - Certificates (T-R03G1802-005, SC-R03G1802-004)

    @Test func certificatesProveThePlainAndModelCounts() throws {
        var checked: Int = 0
        var unique: Int = 0
        var multiple: Int = 0
        var none: Int = 0
        var plain: Int = 0
        for level in try ReplayLevels.all() {
            let found: (result: WeaveSolverResult, witness: WeaveWitness?, certificate: ProductRefutation?) =
                try Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate, got \(found.result)")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            if ReplayLevels.isSmall(level) {
                #expect(proven == ReplayLevels.plainCount(level), "\(level.id): the plain count")
                plain += 1
            }
            #expect(certificate.solutions.count == proven, "\(level.id): listed solutions")
            #expect(certificate.domainSizes == Field.domainSizes(level), "\(level.id): domain sizes")
            if let expected = Self.modelCounts[level.id] {
                #expect(proven == expected, "\(level.id): the model's count")
            } else {
                Issue.record("\(level.id): no model count")
            }
            if let entries = Self.modelEntries[level.id] {
                #expect(certificate.entries.count == entries, "\(level.id): the model's entries")
            } else {
                Issue.record("\(level.id): no model entry count")
            }
            if let witness = found.witness {
                #expect(witness.solutionCount == proven, "\(level.id): solution count")
                #expect(witness.isUnique == (proven == 1), "\(level.id): uniqueness")
            }
            if proven == 0 { none += 1 }
            if proven == 1 { unique += 1 }
            if proven >= 2 { multiple += 1 }
            checked += 1
        }
        // Ten fixtures, three counterexamples and 20 seeded levels; every one but cube is small.
        #expect(checked == 33)
        #expect(plain == 32)
        #expect(unique == 13)
        #expect(multiple == 8)
        #expect(none == 12)
    }

    @Test func namedCertificates() throws {
        // fx-small: unique; [18, 18, 12], 233 entries (25 placement, 207 phase dead ends, the solution 9, 8, 0).
        let fx: Level = try F.fxSmall()
        if let small = try Self.certificate(fx) {
            let unique: Int = try Replay.verifyCertificate(fx, small)
            #expect(unique == 1, "fx-small: unique")
            let sizes: [Int] = [18, 18, 12]
            #expect(small.domainSizes == sizes)
            let expected: [[Int]] = [[9, 8, 0]]
            #expect(small.solutions == expected, "fx-small: the solution")
            #expect(Field.state(fx, values: [9, 8, 0]) == F.fxSolution, "fx-small: the solution is fxSolution")
            #expect(small.entries.count == 233)
            let split: [Int] = [25, 207, 0]
            #expect(Self.deadEndSplit(small) == split, "fx-small: dead ends by constraint")
        } else {
            Issue.record("fx-small: no certificate")
        }
        // cx-strand (counterexample 1): stranded with 1 placement, 1 reachable state, work 5 and 3 entries.
        let strand: Level = try ReplayLevels.strand()
        let result: WeaveSolverResult = try Solver.solve(strand)
        if case .stranded(let count, let reachable, let work, let certificate?) = result {
            #expect(count == 1)
            #expect(reachable == 1)
            #expect(work == 5)
            let entries: [RefutationEntry] = [
                .deadEnd(prefix: [0], constraint: 1), .deadEnd(prefix: [1], constraint: 0), .solution([2]),
            ]
            #expect(certificate.entries == entries, "cx-strand: out of phase, the rock, the target cell")
            let stranded: Int = try Replay.verifyCertificate(strand, certificate)
            #expect(stranded == 1, "cx-strand: proven 1")
        } else {
            Issue.record("cx-strand must be stranded with a certificate, got \(result)")
        }
        // tall, slab, cube and cx-parity: proven unsolvable; duo: proven 14.
        let impossible: [Level] = [try F.tall(), try F.slab(), try F.cube(), try F.cxParity()]
        var proven: Int = 0
        for level in impossible {
            let found: WeaveSolverResult = try Solver.solve(level)
            guard case .unsolvable(_, let certificate?) = found else {
                Issue.record("\(level.id) must be unsolvable with a certificate, got \(found)")
                continue
            }
            #expect(certificate.solutions.isEmpty, "\(level.id): no listed solution")
            let count: Int = try Replay.verifyCertificate(level, certificate)
            #expect(count == 0, "\(level.id): proven unsolvable")
            if count == 0 { proven += 1 }
        }
        #expect(proven == 4)
        let duo: Level = try F.duo()
        if let several = try Self.certificate(duo) {
            let fourteen: Int = try Replay.verifyCertificate(duo, several)
            #expect(fourteen == 14, "duo: 14 weaving placements")
        } else {
            Issue.record("duo: no certificate")
        }
    }

    @Test func wrongDomainSizesAreRefused() throws {
        let small: Level = try F.fxSmall()
        guard let certificate = try Self.certificate(small) else {
            Issue.record("fx-small: no certificate")
            return
        }
        // A phase ring of 13, a cell domain of 17, one size too many, one size too few.
        let wrong: [[Int]] = [[18, 18, 13], [17, 18, 12], [18, 18, 12, 12], [18, 18]]
        for sizes in wrong {
            let changed: ProductRefutation = ProductRefutation(domainSizes: sizes, entries: certificate.entries)
            let error: RefutationError? = Self.refusal(small, changed)
            if case .size = error {} else {
                Issue.record("\(sizes): expected a size refusal, got \(String(describing: error))")
            }
            #expect(error?.reasonCode == "vc.refutation.size", "\(sizes)")
        }
        // Another level's certificate (line: [12]).
        if let other = try Self.certificate(try F.line()) {
            if case .size = Self.refusal(small, other) {} else { Issue.record("expected a size refusal (line)") }
        } else {
            Issue.record("line: no certificate")
        }
    }

    @Test func deadEndThatDoesNotViolateIsRefused() throws {
        var tampered: Int = 0
        for level in [try F.fxSmall(), try F.cxCoherence(), try F.line()] {
            guard let certificate = try Self.certificate(level), let listed = Self.firstSolution(certificate) else {
                Issue.record("\(level.id): no certificate with a listed solution")
                continue
            }
            for constraint in -1...3 {
                var entries: [RefutationEntry] = certificate.entries
                entries[listed.index] = .deadEnd(prefix: listed.values, constraint: constraint)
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
        for level in [try F.fxSmall(), try F.cxCoherence(), try ReplayLevels.strand()] {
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

    @Test func listedSolutionThatDoesNotWeaveIsRefused() throws {
        // The first full-length dead end listed as a solution instead: it does not weave.
        var checked: Int = 0
        for level in [try F.fxSmall(), try F.cxCoherence(), try F.line()] {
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

    // MARK: - Contrast (T-R03G1802-005, SC-R03G1802-005)

    @Test func contrastIsTheFirstListedMoveWithThePhysicalReason() throws {
        var contrasts: Int = 0
        var failed: Int = 0
        for level in try ReplayLevels.all() {
            guard let found = try Self.witness(level) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            guard let contrast = found.contrast else {
                Issue.record("\(level.id): every model witness from the start carries a contrast")
                continue
            }
            let listed: [WeaveMove] = puzzle.moves(in: found.target)
            #expect(listed.contains(contrast.move), "\(level.id): the contrast is a listed move")
            #expect(listed.first == contrast.move, "\(level.id): the contrast is the first listed move")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is accepted by apply")
                continue
            }
            let judged: WeaveJudgement = Field.physicalJudge(level, moved)
            #expect(judged != .woven, "\(level.id): the contrast does not weave")
            #expect(judged == contrast.reason, "\(level.id): reason of the physical judgement")
            contrasts += 1
            let played: (play: Play, refused: Int, named: Bool) = Self.playWithContrast(level, found, contrast.move)
            #expect(played.named, "\(level.id): the contrast has a source id")
            if found.moveCount + 1 <= level.budget && !level.certifiedImpossible {
                #expect(played.refused == 0, "\(level.id): every action accepted")
                #expect(played.play.outcome == .failedCommit(contrast.reason), "\(level.id): failed commit")
                failed += 1
            } else if level.certifiedImpossible {
                #expect(played.play.outcome == .impossible, "\(level.id): a flagged level commits impossible")
            } else {
                // The witness spends the budget, so the play refuses a move (budgetExhausted).
                #expect(played.refused >= 1, "\(level.id): the move past the budget is refused")
            }
        }
        // The model: 20 witnesses, each with a contrast; 18 fit witness + 1 within the budget and are not flagged
        // (cx-flag is flagged; cx-tight spends its budget).
        #expect(contrasts == 20)
        #expect(failed == 18)
    }

    @Test func namedContrasts() throws {
        // fx-small: s0 +x at the target (0, 0, 1) → (1, 0, 1) leaves all three targets dark.
        let small: Level = try F.fxSmall()
        if let found = try Self.witness(small), let contrast = found.contrast {
            #expect(found.target == F.fxSolution)
            #expect(found.moves == Self.fxWitness())
            #expect(contrast.move == Self.step(0, .plusX), "fx-small s0 +x")
            let reason: WeaveJudgement = .unwoven(missing: [0, 1, 2], burning: [])
            #expect(contrast.reason == reason)
            #expect(contrast.reason.canonicalText == "unwoven:0,1,2:")
            let played: (play: Play, refused: Int, named: Bool) = Self.playWithContrast(small, found, contrast.move)
            #expect(played.refused == 0)
            #expect(played.play.outcome == .failedCommit(reason))
            #expect(played.play.outcome.canonicalText == "failedCommit:unwoven:0,1,2:")
            #expect(played.play.moves == 5)
        } else {
            Issue.record("fx-small has a witness with a contrast")
        }
        // cx-coherence: target phases 11, 11 after s1 −1; s0 +1 (both anchored) puts target 0 out of phase.
        let coherence: Level = try F.cxCoherence()
        if let found = try Self.witness(coherence), let contrast = found.contrast {
            if let minus = Self.turn(1, -1) {
                let expected: [WeaveMove] = [minus]
                #expect(found.moves == expected, "cx-coherence s1 −1")
            } else {
                Issue.record("s1 −1 is a dial turn")
            }
            #expect(found.target == F.state([[0, 0, 0], [2, 0, 0]], [11, 11]))
            #expect(contrast.move == Self.turn(0, 1), "cx-coherence s0 +1")
            let reason: WeaveJudgement = .unwoven(missing: [0], burning: [])
            #expect(contrast.reason == reason)
            #expect(contrast.reason.canonicalText == "unwoven:0:")
            let played: (play: Play, refused: Int, named: Bool) = Self.playWithContrast(coherence, found,
                                                                                        contrast.move)
            #expect(played.refused == 0)
            #expect(played.play.outcome == .failedCommit(reason), "cx-coherence failed commit")
        } else {
            Issue.record("cx-coherence has a witness with a contrast")
        }
    }

    // MARK: - Witness checks (T-R03G1802-005, FR-R03G1802-009)

    @Test func everyWitnessWithinBudgetVerifies() throws {
        var verified: Int = 0
        var witnesses: Int = 0
        for level in try ReplayLevels.all() {
            guard let found = try Self.witness(level) else { continue }
            witnesses += 1
            let expected: Bool = found.moveCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            let puzzle: Puzzle = Puzzle(level: level)
            let reached: WeaveState? = PuzzleReplay.replayed(puzzle, moves: found.moves, from: level.startState)
            #expect(reached == found.target, "\(level.id): the moves reach the target")
            #expect(puzzle.isBoard(found.target), "\(level.id): the target is a board")
            #expect(Field.physicalJudge(level, found.target) == .woven, "\(level.id): the target weaves")
            #expect(found.contradictsFlag == level.certifiedImpossible, "\(level.id): the flag contradiction")
            #expect(Replay.actions(for: found, in: level).count == found.moves.count + 1, "\(level.id): actions")
        }
        // 20 witnesses: all but cx-tight (4 > 3) and cx-flag (flagged) verify.
        #expect(witnesses == 20)
        #expect(verified == 18)
    }

    @Test func tamperedWitnessesDoNotVerify() throws {
        var tampered: Int = 0
        for level in try ReplayLevels.all() {
            guard let found = try Self.witness(level), !found.moves.isEmpty,
                  Replay.verify(level, witness: found) else { continue }
            var dropped: [WeaveMove] = found.moves
            dropped.removeLast()
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: found.target, moves: dropped)),
                    "\(level.id): one move dropped")
            let last: Int = found.target.phases.count - 1
            var phases: [Int] = found.target.phases
            phases[last] = (phases[last] + 1) % 12
            let off: WeaveState = WeaveState(positions: found.target.positions, phases: phases)
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: off, moves: found.moves)),
                    "\(level.id): target one phase off")
            tampered += 1
        }
        #expect(tampered == 18)
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() throws {
        // cx-tight (counterexample 3): budget 3; the witness needs 4 turns (s0 +1 four times, phase 0 → 4).
        let tight: Level = try ReplayLevels.tight()
        guard let found = try Self.witness(tight) else {
            Issue.record("cx-tight is solvable")
            return
        }
        #expect(tight.budget == 3)
        #expect(found.moveCount == 4)
        var four: [WeaveMove] = []
        for _ in 0..<4 {
            if let plus = Self.turn(0, 1) { four.append(plus) }
        }
        #expect(found.moves == four)
        #expect(found.target == F.state([[0, 0, 0]], [4]))
        #expect(!found.contradictsFlag)
        #expect(!Replay.verify(tight, witness: found), "over budget")
        let reached: WeaveState? = PuzzleReplay.replayed(Puzzle(level: tight), moves: found.moves,
                                                         from: tight.startState)
        #expect(reached == found.target, "the puzzle check alone would accept it")
        var play: Play = Play(level: tight)
        var reasons: [Reason] = []
        for action in Replay.actions(for: found, in: tight) {
            if case .failure(let rejection) = play.apply(action) { reasons.append(rejection.reason) }
        }
        let expectedReasons: [Reason] = [.budgetExhausted]
        #expect(reasons == expectedReasons, "refusals")
        #expect(play.moves == 3)
        #expect(play.outcome != .solved, "not solved")
    }

    @Test func flaggedLevelDoesNotVerify() throws {
        // cx-wrap verifies; cx-flag (counterexample 2, cx-wrap's data flagged) does not, though it weaves physically.
        let wrap: Level = try F.cxWrap()
        guard let plain = try Self.witness(wrap) else {
            Issue.record("cx-wrap is solvable")
            return
        }
        #expect(Replay.verify(wrap, witness: plain))
        #expect(!plain.contradictsFlag)
        let flagged: Level = try ReplayLevels.flag()
        guard let found = try Self.witness(flagged) else {
            Issue.record("cx-flag is physically solvable")
            return
        }
        #expect(flagged.certifiedImpossible)
        #expect(found.contradictsFlag)
        if let minus = Self.turn(0, -1) {
            let expected: [WeaveMove] = [minus]
            #expect(found.moves == expected, "s0 −1")
        } else {
            Issue.record("s0 −1 is a dial turn")
        }
        #expect(found.target == F.state([[0, 0, 0]], [11]))
        #expect(found.moveCount <= flagged.budget)
        #expect(!Replay.verify(flagged, witness: found))
        var play: Play = Play(level: flagged)
        var refused: Int = 0
        for action in Replay.actions(for: found, in: flagged) {
            if case .failure = play.apply(action) { refused += 1 }
        }
        #expect(refused == 0)
        #expect(play.outcome == .impossible)
        #expect(play.state == found.target)
    }

    @Test func actionListIsAsStated() throws {
        let level: Level = try F.fxSmall()
        let short: WeaveWitness = Self.handWitness(target: F.fxSolution, moves: Self.fxWitness())
        let expected: [Action] = [
            .move(source: "s1", axis: 1, tick: 1), .move(source: "s1", axis: 1, tick: 2),
            .turn(source: "s1", direction: 1, tick: 3), .turn(source: "s1", direction: 1, tick: 4), .commit(tick: 5),
        ]
        #expect(Replay.actions(for: short, in: level) == expected)
        #expect(Replay.verify(level, witness: short))
        if let found = try Self.witness(level) {
            #expect(Replay.actions(for: found, in: level) == expected, "the solver's witness (acceptance scenario)")
            #expect(Replay.verify(level, witness: found))
        } else {
            Issue.record("fx-small is solvable")
        }
        // Six moves (s1 +1 then −1 added) where four suffice: `verify` checks legality, weaving and the budget (10),
        // not minimality, which `PuzzleValidator.certify` proves (certifyAgreesWithWitnesses).
        var around: [WeaveMove] = Self.fxWitness()
        if let plus = Self.turn(1, 1), let minus = Self.turn(1, -1) {
            around.append(plus)
            around.append(minus)
        }
        let long: WeaveWitness = Self.handWitness(target: F.fxSolution, moves: around)
        #expect(long.moveCount == 6)
        #expect(Replay.verify(level, witness: long))
        // No moves: only a commit, of a start that does not weave.
        let none: WeaveWitness = Self.handWitness(target: level.startState, moves: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: none, in: level) == commitOnly)
        #expect(!Replay.verify(level, witness: none))
        // Targets that are not boards: the locked s0 turned, a phase of 12, s1 on the rock, s1 on s0's cell, s1 out of
        // the lattice, a source missing, a phase missing.
        let turnedLock: WeaveState = F.state([[0, 0, 1], [2, 2, 0]], [5, 0])
        let twelve: WeaveState = F.state([[0, 0, 1], [2, 2, 0]], [4, 12])
        let onRock: WeaveState = F.state([[0, 0, 1], [0, 1, 1]], [4, 0])
        let shared: WeaveState = F.state([[0, 0, 1], [0, 0, 1]], [4, 0])
        let outside: WeaveState = F.state([[0, 0, 1], [3, 2, 0]], [4, 0])
        let missingSource: WeaveState = F.state([[0, 0, 1]], [4, 0])
        let missingPhase: WeaveState = F.state([[0, 0, 1], [2, 2, 0]], [4])
        for target in [turnedLock, twelve, onRock, shared, outside, missingSource, missingPhase] {
            #expect(!Replay.verify(level, witness: Self.handWitness(target: target, moves: Self.fxWitness())),
                    "\(target.positions.count) cells, \(target.phases) is not a board")
        }
        // A move naming no source (source 2, turn control 4): no action list at all, so the witness is refused.
        var strayMoves: [[WeaveMove]] = [[Self.step(2, .plusX)]]
        if let outside = Self.turn(4, 1) {
            strayMoves.append([outside])
        } else {
            Issue.record("control 4 +1 is a dial turn")
        }
        #expect(strayMoves.count == 2)
        for moves in strayMoves {
            #expect(moves.count == 1)
            let stray: WeaveWitness = Self.handWitness(target: level.startState, moves: moves)
            #expect(Replay.actions(for: stray, in: level).isEmpty, "\(moves): no source id")
            #expect(!Replay.verify(level, witness: stray))
            if let move = moves.first { #expect(Replay.action(move, in: level, tick: 1) == nil) }
        }
        // The witness with an unknown move appended after valid ones: still no list.
        var tail: [WeaveMove] = Self.fxWitness()
        tail.append(Self.step(2, .plusX))
        #expect(Replay.actions(for: Self.handWitness(target: F.fxSolution, moves: tail), in: level).isEmpty)
    }

    // MARK: - Replay digest (T-R03G1802-007, FR-R03G1802-010)

    /// The spec's 23 actions on r03-g18-fx-small (budget 10; start s0 (0, 0, 1) phase 4 locked, s1 (2, 0, 0) phase
    /// 10; only fxSolution weaves). Comments give the refusal or source 1's cell and phase and the steps after.
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.undo(tick: 0))                                  // 1: refused: nothingToUndo
        s.append(.redo(tick: 0))                                  // 2: refused: nothingToRedo
        s.append(.move(source: "s2", axis: 0, tick: 1))           // 3: refused: unknownSource (2 sources)
        s.append(.move(source: "s1", axis: 6, tick: 1))           // 4: refused: badDirection
        s.append(.turn(source: "s0", direction: 1, tick: 1))      // 5: refused: lockedPhase
        s.append(.move(source: "s0", axis: 1, tick: 1))           // 6: refused: blockedCell (rock at (0, 1, 1))
        s.append(.move(source: "s1", axis: 1, tick: 1))           // 7: (2, 1, 0) p10; 1 step
        s.append(.move(source: "s1", axis: 1, tick: 1))           // 8: refused: staleTick
        s.append(.commit(tick: 2))                                // 9: failedCommit unwoven:0,1,2:, play open
        s.append(.move(source: "s1", axis: 1, tick: 3))           // 10: (2, 2, 0) p10; 2
        s.append(.turn(source: "s1", direction: 1, tick: 4))      // 11: p11; 3
        s.append(.turn(source: "s1", direction: 1, tick: 5))      // 12: p0 (fxSolution, not committed); 4
        var tick: Int = 6
        for direction in [1, -1, 1, -1, 1, -1] {                  // 13 … 18: p1, p0, p1, p0, p1, p0; 5 … 10
            s.append(.turn(source: "s1", direction: direction, tick: tick))
            tick += 1
        }
        s.append(.turn(source: "s1", direction: 1, tick: 12))     // 19: refused: budgetExhausted
        s.append(.undo(tick: 13))                                 // 20: p1; 9
        s.append(.redo(tick: 14))                                 // 21: p0; 10
        s.append(.commit(tick: 15))                               // 22: solved
        s.append(.move(source: "s1", axis: 0, tick: 16))          // 23: refused: levelEnded
        return s
    }

    /// The spec's expected kind of each action of ``script()``: `accepted`, `failedCommit`, `solved`, or the refusal
    /// reason's raw value.
    static let expectedKinds: [String] = [
        "nothingToUndo", "nothingToRedo", "unknownSource", "badDirection", "lockedPhase", "blockedCell", "accepted",
        "staleTick", "failedCommit", "accepted", "accepted", "accepted", "accepted", "accepted", "accepted",
        "accepted", "accepted", "accepted", "budgetExhausted", "accepted", "accepted", "solved", "levelEnded",
    ]

    /// After each action of ``script()``: source 1's y (its x stays 2 and its z 0; source 0 stays (0, 0, 1) phase 4).
    static let expectedY: [Int] = [0, 0, 0, 0, 0, 0, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2]
    /// After each action: source 1's phase.
    static let expectedPhase: [Int] = [10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 11, 0, 1, 0, 1, 0, 1, 0, 0, 1, 0, 0, 0]
    /// After each action: the steps spent.
    static let expectedSteps: [Int] = [0, 0, 0, 0, 0, 0, 1, 1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 10, 9, 10, 10, 10]
    /// The actions of ``script()`` (1-based) that are refused, so their fingerprint repeats the one before.
    static let refusedActions: Set<Int> = [1, 2, 3, 4, 5, 6, 8, 19, 23]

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

    @Test func scriptKindsEqualTheSpecTable() throws {
        let level: Level = try F.fxSmall()
        let actions: [Action] = Self.script()
        #expect(actions.count == 23)
        #expect(Self.expectedKinds.count == 23)
        #expect(Self.expectedY.count == 23)
        #expect(Self.expectedPhase.count == 23)
        #expect(Self.expectedSteps.count == 23)
        var play: Play = Play(level: level)
        var kinds: [String] = []
        for index in 0..<actions.count {
            let result: Result<Play.Outcome, ActionRejected> = play.apply(actions[index])
            kinds.append(Self.kind(result))
            let expected: WeaveState = F.state([[0, 0, 1], [2, Self.expectedY[index], 0]],
                                               [4, Self.expectedPhase[index]])
            #expect(play.state == expected, "state after action \(index + 1)")
            #expect(play.moves == Self.expectedSteps[index], "steps after action \(index + 1)")
            if index == 5 {
                if case .failure(let rejection) = result {
                    #expect(rejection.cue == .bumpCell, "the rock bumps")
                }
            }
            if index == 8 {
                let judged: WeaveJudgement = .unwoven(missing: [0, 1, 2], burning: [])
                #expect(Field.physicalJudge(level, play.state) == judged)
                #expect(play.outcome == .failedCommit(judged), "the first commit fails, play open")
                #expect(play.outcome.canonicalText == "failedCommit:unwoven:0,1,2:")
                #expect(!play.outcome.hasEnded)
            }
            if index == 11 {
                #expect(play.state == F.fxSolution, "the woven state after action 12")
                #expect(play.outcome == .open, "woven but not committed")
            }
            if index == 20 {
                #expect(play.state == F.fxSolution, "redo returns to the woven state")
            }
        }
        #expect(kinds == Self.expectedKinds)
        // Nine of the ten refusal reasons appear, each exactly once; anchoredSource is shown on line.
        var seenReasons: Int = 0
        for reason in Reason.allCases {
            var seen: Int = 0
            for found in kinds where found == reason.rawValue { seen += 1 }
            if reason == .anchoredSource {
                #expect(seen == 0, "anchoredSource is not in the list")
            } else {
                #expect(seen == 1, "\(reason) once")
                seenReasons += 1
            }
        }
        #expect(seenReasons == 9)
        #expect(Reason.allCases.count == 10)
        #expect(play.state == F.fxSolution)
        #expect(play.moves == 10)
        #expect(play.outcome == .solved)
    }

    @Test func anchoredSourceIsRefusedOnLine() throws {
        let level: Level = try F.line()
        #expect(level.anchored == [0])
        var play: Play = Play(level: level)
        let before: String = play.fingerprint
        let result: Result<Play.Outcome, ActionRejected> = play.apply(.move(source: "s0", axis: 0, tick: 0))
        if case .failure(let rejection) = result {
            #expect(rejection.reason == .anchoredSource)
            #expect(rejection.cue == .lockSource)
        } else {
            Issue.record("move s0 +x on line must be refused, got \(result)")
        }
        #expect(play.fingerprint == before, "the fingerprint is unchanged")
        #expect(play.state == level.startState)
        #expect(play.moves == 0)
        #expect(play.tick == nil, "a refusal takes no tick")
        let refused: [Action] = [.move(source: "s0", axis: 0, tick: 0)]
        #expect(Replay.digest(level, actions: refused) == FingerprintChain.digest([before, before]))
        // The refusal took no tick, so a turn at tick 0 is accepted.
        let accepted: Result<Play.Outcome, ActionRejected> = play.apply(.turn(source: "s0", direction: 1, tick: 0))
        #expect(Self.kind(accepted) == "accepted")
        #expect(play.moves == 1)
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try F.fxSmall()
        let hash: String = Replay.digest(level, actions: Self.script())
        #expect(hash.count == 64)
        if Self.pinnedDigest == "RECORD" { print("RECORD WavefrontWeaverReplayTests replay digest: \(hash)") }
        F.checkPin("replay digest", hash, Self.pinnedDigest)
    }

    @Test func digestEqualsTheChainOfCollectedFingerprints() throws {
        let level: Level = try F.fxSmall()
        let actions: [Action] = Self.script()
        let value: String = Replay.digest(level, actions: actions)
        let lines: [String] = Self.fingerprints(level, actions: actions)
        #expect(lines.count == 24)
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
        // the last tick); every accepted action here changes the state, the steps or the outcome.
        for k in 1...23 {
            if Self.refusedActions.contains(k) {
                #expect(lines[k] == lines[k - 1], "action \(k) refused")
            } else {
                #expect(lines[k] != lines[k - 1], "action \(k) accepted")
            }
        }
        // The undo (action 20) restores the snapshot after action 17 (phase 1, 9 steps) and the redo (21) the one after
        // action 18 (phase 0, 10 steps), exactly.
        #expect(lines[20] == lines[17], "undo restores the fingerprint after action 17")
        #expect(lines[21] == lines[18], "redo restores the fingerprint after action 18")
        #expect(lines[14] != lines[12], "same state, more steps spent")
        #expect(lines[22] != lines[21], "the weaving commit")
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
        // Action 7 with +x: s1 at (2, 0, 0) cannot leave the lattice (blockedCell), so it takes no tick and action 8
        // (s1 +y on tick 1) is accepted instead of stale. The play ends exactly as before (fxSolution, 10 steps,
        // solved), yet the digest differs, because it records every intermediate fingerprint.
        var changed: [Action] = actions
        changed[6] = .move(source: "s1", axis: 0, tick: 1)
        let changedDigest: String = Replay.digest(level, actions: changed)
        #expect(changedDigest != first)
        var changedPlay: Play = Play(level: level)
        var kinds: [String] = []
        for action in changed { kinds.append(Self.kind(changedPlay.apply(action))) }
        #expect(kinds[6] == "blockedCell")
        #expect(kinds[7] == "accepted")
        #expect(changedPlay.state == F.fxSolution)
        #expect(changedPlay.moves == 10)
        #expect(changedPlay.outcome == .solved)
        let original: [String] = Self.fingerprints(level, actions: actions)
        let lines: [String] = Self.fingerprints(level, actions: changed)
        #expect(lines[7] == lines[6], "the changed action is refused")
        #expect(lines[7] != original[7])
        for k in 8...23 { #expect(lines[k] == original[k], "line \(k) after the paths rejoin") }
    }

    // MARK: - Shared pipeline (T-R03G1802-007, FR-R03G1802-012, SC-R03G1802-007)

    @Test func certifyAgreesWithWitnesses() throws {
        var certified: Int = 0
        var uniqueLevels: Int = 0
        for level in try ReplayLevels.all() {
            guard !level.certifiedImpossible, ReplayLevels.isSmall(level), let found = try Self.witness(level),
                  found.isUnique, found.moveCount >= 1 else { continue }
            uniqueLevels += 1
            let rules: Puzzle = Puzzle(level: level)
            let branching: Int = max(1, 8 * level.sourceCells.count)
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: found.moveCount,
                                                            maxBranching: branching, nodeBudget: 1_000_000)
            let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                rulesID: rules.rulesID, start: level.startState, solution: found.moves, budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(stored, rules: rules)
            #expect(certificate.verdict == .valid, "\(level.id): verdict")
            #expect(certificate.shortest == found.moveCount, "\(level.id): shortest")
            #expect(Self.plainShortest(level) == found.moveCount, "\(level.id): plain breadth-first depth")
            if certificate.verdict == .valid && certificate.shortest == found.moveCount { certified += 1 }
        }
        // fx-small, cx-coherence, cx-wrap, line, line-long, cx-tight and sf-12, 17, 18, 19, 20 (cx-flag is flagged;
        // the model's other solvable levels, duo among them, have several placements).
        #expect(certified == uniqueLevels, "every small unique level")
        #expect(uniqueLevels == 11)
        #expect(certified >= 5)
    }

    @Test func pipelinePartsCarryMovesCountAndWork() throws {
        var checked: Int = 0
        for level in try ReplayLevels.all() {
            guard let found = try Self.witness(level) else { continue }
            let parts: (solution: [WeaveMove], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.moves, "\(level.id): solution")
            #expect(parts.shortest == found.moveCount, "\(level.id): shortest")
            #expect(parts.shortest == found.moves.count, "\(level.id): shortest is the move count")
            #expect(parts.explored == found.work, "\(level.id): explored")
            #expect(parts.explored == found.searchWork + found.states, "\(level.id): work is nodes plus states")
            checked += 1
        }
        #expect(checked == 20)
        // fx-small: 4 moves, work 253 + 227 = 480 (spec §Model predictions).
        if let small = try Self.witness(try F.fxSmall()) {
            let parts: (solution: [WeaveMove], shortest: Int, explored: Int) = Replay.pipelineParts(small)
            #expect(parts.solution == Self.fxWitness())
            #expect(parts.shortest == 4)
            #expect(parts.explored == 480)
        } else {
            Issue.record("fx-small is solvable")
        }
    }
}
