// PhasePrismReplayTests — feature R03-G08-02 T-R03G0802-005 and T-R03G0802-007 (agent B) (User Stories 3, 4 and 5;
// FR-R03G0802-009, 010, 012; SC-R03G0802-004 … 007; research P6, P7, P9; contracts/phase-prism-solver.md). The public
// checks of Phase Prism's solver output, the replay digest and the shared pipeline:
// - Certificates: every certificate of the small levels (each at most 4,096 settings, r03-g08-cx-one-harmonic
//   included) is accepted by `verifyCertificate`, which returns the count of an independent brute force in this file
//   (every domain index vector of `PhasePrismCrystal.variables` in odometer order, built by `setting(_:values:)` and
//   judged by `physicalJudge` == solved); the listed solutions equal the brute force's. fx-small is unique (1),
//   r03-g08-r-loose has 4 solutions. The hand-worked certificate of counterexample 1 is accepted and equals the
//   solver's. Refused: wrong domain sizes (size), a dead end whose packet some completion delivers (notViolated, at
//   the root and at phase 3, and in place of every listed solution under every constraint number), a removed entry
//   (gap), a repeated entry (overlap), and listed solutions that do not solve (notSolved).
// - Contrast: every reported contrast is listed by `moves(in:)`, accepted by `apply`, does not solve, and its reason
//   equals `physicalJudge` of its setting; where witness moves + 1 < budget and the level is not
//   `certifiedImpossible`, the witness actions, the contrast as one action and a commit give exactly
//   `failedCommit(reason)`. pp-still (no variables, solved at the start) reports `noContrast`.
// - Witness checks: `verify` is true for every witness within budget; false for a dropped move, a target off by one
//   phase, a witness needing more moves than the budget (fx-small with budget 2) and a `certifiedImpossible` level;
//   false for five moves where three suffice, though the play solves. `actions(for:)` gives the stated list.
// - Replay digest: a fixed 20-action list on r03-g08-fx-small (turns, 7 refusals, undo, redo, restart, commits) has a
//   pinned digest (RECORD rule); it equals `FingerprintChain.digest` of the fingerprints collected here; one changed
//   action changes it.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness moves (minLength 1, maxLength = move
//   count, nodeBudget 1,000,000) gives `valid` with shortest equal to the move count on at least 5 small levels;
//   `pipelineParts` gives (moves, moveCount, work).
//
// Pinning rule (tasks.md): while `pinnedDigest` is nil the digest test prints the computed digest and records an issue
// ("RECORD: pin …"); the lead pins the value after two agreeing host runs.
//
// Levels defined here (numbers confirmed by an independent exact model on 2026-12-06):
// - r03-g08-r-loose: 2 lanes, 2 layers; chambers c0 (lane 0, layer 1, arm 0, phase 0) and c1 (lane 0, layer 2, arm 0,
//   phase 0), both adjustable; one packet from 0 at harmonic 1 with bead (1, 1); no traps. The bead is full exactly
//   when c0 is at phase 2; c1 lies below every bead and trap, so 4 of 16 settings solve; fewest moves 2.
// - r03-g08-fx-small at start phases (1, 0, 1) with B at 3 ("far"): the fx-small crystal, 5 moves from its solution.
// - fx-small with budget 2 (r03-g08-r-tight) and fx-small marked `certifiedImpossible` (r03-g08-r-marked).
// Counterexample 1 (`r03-g08-cx-one-harmonic`, one chamber arm 1): at phases 0, 1, 2 packet A's bead (1, 0) is dim;
// at phase 3 A is full and B's bead (1, 1) is dark; so its certificate is four dead ends [0]:0, [1]:0, [2]:0, [3]:1.
// Explicit types, plain loops; no mutating call inside an expectation.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhasePrismCore

@Suite struct PhasePrismReplayTests {
    typealias Level = PhasePrismLevel
    typealias Crystal = PhasePrismCrystal
    typealias Puzzle = PhasePrismPuzzle
    typealias Play = PhasePrismPlay
    typealias Action = PhasePrismAction
    typealias Replay = PhasePrismReplay
    typealias Solver = PhasePrismSolver
    typealias LT = PhasePrismLevelTests
    typealias Fixture = PrismCounterexampleFixture

    /// The pinned digest of ``script()`` on r03-g08-fx-small. Nil until the lead pins the value printed by two agreeing
    /// host runs (T-R03G0802-007); the simulators must reproduce it.
    static let pinnedDigest: String? =
        "618f5a6c40ea21b41eab0e6f5310c359b1d6988ed586623b6ed0382e1c9a4e21"

    // MARK: - Levels

    /// r03-g08-r-loose (file header): 4 of 16 settings solve (c0 at phase 2, c1 free).
    static func loose() throws -> Level {
        try Level(id: "r03-g08-r-loose", lanes: 2, layers: 2,
                  chambers: [PrismChamber(lane: 0, layer: 1, arm: 0, phase: 0, adjustable: true),
                             PrismChamber(lane: 0, layer: 2, arm: 0, phase: 0, adjustable: true)],
                  packets: [PrismPacket(source: 0, harmonic: 1, allowed: [1], beads: [PrismFacet(layer: 1, lane: 1)])],
                  traps: [], budget: 6)
    }

    /// The fx-small crystal at start phases (1, 0, 1) with B at harmonic 3: 5 moves from (0, 1, 3) with B at 1.
    static func far() throws -> Level {
        try Fixture.small(phases: [1, 0, 1], harmonic: 3)
    }

    /// The fx-small crystal with the given id, budget and flag.
    static func small(id: String, budget: Int = 6, certifiedImpossible: Bool = false) throws -> Level {
        try Level(id: id, lanes: 3, layers: 3, chambers: LT.smallChambers, packets: LT.smallPackets,
                  traps: LT.smallTraps, budget: budget, certifiedImpossible: certifiedImpossible)
    }

    /// The small levels (each at most 4,096 settings): the R03-G08-01 fixtures within that size, counterexample 1
    /// without its flag, r03-g08-r-loose and the far fx-small.
    static func smallLevels() throws -> [Level] {
        var result: [Level] = []
        result.append(try LT.fxSmall())
        result.append(try LT.cxOneHarmonic())
        result.append(try LT.cxHalfBead())
        result.append(try LT.cxRecombine())
        result.append(try LT.cxTuned())
        result.append(try LT.four())
        result.append(try LT.still())
        result.append(try Fixture.oneHarmonic(certifiedImpossible: false))
        result.append(try Self.loose())
        result.append(try Self.far())
        return result
    }

    /// The small levels with a solving setting, none marked `certifiedImpossible`.
    static func solvableLevels() throws -> [Level] {
        var result: [Level] = []
        result.append(try LT.fxSmall())
        result.append(try LT.cxHalfBead())
        result.append(try LT.cxRecombine())
        result.append(try LT.cxTuned())
        result.append(try LT.still())
        result.append(try Self.loose())
        result.append(try Self.far())
        return result
    }

    // MARK: - Brute force (independent of the solver)

    /// The solving settings (domain index vectors, odometer order) and the fewest dial steps to any of them.
    struct Brute {
        let solutions: [[Int]]
        let fewest: Int?
    }

    /// The domain size of every variable, recomputed from the level: |allowed| per adjustable packet in packet order,
    /// then 4 per adjustable chamber.
    static func sizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        for packet in level.packets where packet.allowed.count > 1 { result.append(packet.allowed.count) }
        for chamber in level.chambers where chamber.adjustable { result.append(4) }
        return result
    }

    /// Every domain index vector of `sizes` in odometer order (last variable fastest); `[[]]` for no variables.
    static func vectors(_ sizes: [Int]) -> [[Int]] {
        var current: [Int] = Array(repeating: 0, count: sizes.count)
        var result: [[Int]] = []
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

    /// The brute force of `level`, or nil above 4,096 settings.
    static func brute(_ level: Level) -> Brute? {
        let domain: [Int] = Self.sizes(level)
        var total: Int = 1
        for size in domain { total *= size }
        if total > 4_096 { return nil }
        var solutions: [[Int]] = []
        var fewest: Int? = nil
        for values in Self.vectors(domain) {
            guard let setting = Crystal.setting(level, values: values) else {
                Issue.record("\(level.id): no setting for \(values)")
                continue
            }
            if Crystal.physicalJudge(level, setting) != .solved { continue }
            solutions.append(values)
            if let steps = Crystal.dialSteps(level, from: level.startSetting, to: setting) {
                if fewest == nil || steps < fewest ?? 0 { fewest = steps }
            }
        }
        return Brute(solutions: solutions, fewest: fewest)
    }

    // MARK: - Helpers

    /// The solver's witness (solved or trivial, else nil) and certificate (of the witness or an unsolvable result).
    static func outcome(_ level: Level) throws -> (witness: PrismWitness?, certificate: ProductRefutation?) {
        let result: PrismSolverResult = try Solver.solve(level)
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
    static func witness(_ level: Level) throws -> PrismWitness? {
        try outcome(level).witness
    }

    /// The solver's certificate of `level`, or nil.
    static func certificate(_ level: Level) throws -> ProductRefutation? {
        try outcome(level).certificate
    }

    /// `witness` with its target and moves replaced, every other field kept.
    static func rebuilt(_ witness: PrismWitness, target: PrismSetting, moves: [PrismMove]) -> PrismWitness {
        PrismWitness(target: target, moves: moves, changedVariables: witness.changedVariables,
                     solutionCount: witness.solutionCount, work: witness.work, contrast: witness.contrast,
                     certificate: witness.certificate, contradictsFlag: witness.contradictsFlag)
    }

    /// A hand-made witness of `moves` to `target` (no contrast, no certificate).
    static func handWitness(target: PrismSetting, moves: [PrismMove]) -> PrismWitness {
        PrismWitness(target: target, moves: moves, changedVariables: 0, solutionCount: 1, work: 1, contrast: nil,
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

    /// The hand-worked certificate of counterexample 1 (file header): one variable (the chamber, 4 phases).
    static func oneHarmonicCertificate() -> ProductRefutation {
        ProductRefutation(domainSizes: [4], entries: [
            .deadEnd(prefix: [0], constraint: 0), .deadEnd(prefix: [1], constraint: 0),
            .deadEnd(prefix: [2], constraint: 0), .deadEnd(prefix: [3], constraint: 1),
        ])
    }

    /// A chamber move.
    static func c(_ chamber: Int, _ direction: Int) -> PrismMove {
        PrismMove(variable: .chamber(chamber), direction: direction)
    }

    /// A harmonic move.
    static func h(_ packet: Int, _ direction: Int) -> PrismMove {
        PrismMove(variable: .harmonic(packet: packet), direction: direction)
    }

    /// The fx-small solution: phases (0, 1, 3), B at harmonic 1.
    static let smallSolution: PrismSetting = PrismSetting(phases: [0, 1, 3], harmonics: [1, 1])

    // MARK: - Certificates (T-R03G0802-005, SC-R03G0802-004)

    @Test func certificatesProveTheBruteForceCount() throws {
        var checked: Int = 0
        var unique: Int = 0
        var multiple: Int = 0
        for level in try Self.smallLevels() {
            guard let expected = Self.brute(level) else {
                Issue.record("\(level.id): more than 4,096 settings")
                continue
            }
            let found: (witness: PrismWitness?, certificate: ProductRefutation?) = try Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == expected.solutions.count, "\(level.id): proven count")
            #expect(certificate.solutions == expected.solutions, "\(level.id): listed solutions")
            #expect(certificate.domainSizes == Self.sizes(level), "\(level.id): domain sizes")
            #expect(Replay.domainSizes(level) == Self.sizes(level), "\(level.id): replay domain sizes")
            if let witness = found.witness {
                #expect(witness.solutionCount == expected.solutions.count, "\(level.id): solution count")
                #expect(witness.isUnique == (expected.solutions.count == 1), "\(level.id): uniqueness")
                #expect(witness.moveCount == expected.fewest, "\(level.id): fewest moves")
            } else {
                #expect(expected.solutions.isEmpty, "\(level.id): no witness only when nothing solves")
            }
            if proven == 1 { unique += 1 }
            if proven >= 2 { multiple += 1 }
            checked += 1
        }
        #expect(checked == 10)
        #expect(unique >= 4)
        #expect(multiple >= 1)
    }

    @Test func uniqueMultiAndImpossibleLevelsAreProven() throws {
        let cases: [(Level, Int)] = [
            (try LT.fxSmall(), 1), (try Self.loose(), 4), (try LT.cxOneHarmonic(), 0),
            (try Fixture.oneHarmonic(certifiedImpossible: false), 0),
        ]
        for (level, count) in cases {
            #expect(Self.brute(level)?.solutions.count == count, "\(level.id): brute force")
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == count, "\(level.id)")
        }
        // fx-small: variables (B, c0, c1, c2); B at 1 is index 0, phases (0, 1, 3).
        let small: ProductRefutation? = try Self.certificate(try LT.fxSmall())
        let expected: [[Int]] = [[0, 0, 1, 3]]
        #expect(small?.solutions == expected)
        // Counterexample 1 with its flag is unsolvable, never a witness.
        let flagged: PrismSolverResult = try Solver.solve(try LT.cxOneHarmonic())
        if case .unsolvable = flagged {} else { Issue.record("cx-one-harmonic must be unsolvable, got \(flagged)") }
    }

    @Test func handWrittenCertificateIsAcceptedAndEqualsTheSolvers() throws {
        let levels: [Level] = [try LT.cxOneHarmonic(), try Fixture.oneHarmonic(certifiedImpossible: false)]
        for level in levels {
            let certificate: ProductRefutation = Self.oneHarmonicCertificate()
            #expect(Self.refusal(level, certificate) == nil, "\(level.id): accepted")
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == 0, "\(level.id)")
            let solver: ProductRefutation? = try Self.certificate(level)
            #expect(solver == certificate, "\(level.id): the solver's certificate")
        }
    }

    @Test func wrongDomainSizesAreRefused() throws {
        let error: RefutationError? = Self.refusal(try LT.fxSmall(), Self.oneHarmonicCertificate())
        if case .size = error {} else { Issue.record("expected a size refusal, got \(String(describing: error))") }
        #expect(error?.reasonCode == "vc.refutation.size")
        let entries: [RefutationEntry] = Self.oneHarmonicCertificate().entries
        let three: ProductRefutation = ProductRefutation(domainSizes: [3], entries: entries)
        if case .size = Self.refusal(try LT.cxOneHarmonic(), three) {} else { Issue.record("expected a size refusal") }
        let extra: ProductRefutation = ProductRefutation(domainSizes: [4, 4], entries: [.deadEnd(prefix: [],
                                                                                              constraint: 0)])
        if case .size = Self.refusal(try LT.cxOneHarmonic(), extra) {} else { Issue.record("expected a size refusal") }
    }

    @Test func deadEndWhosePacketSomeCompletionDeliversIsRefused() throws {
        let level: Level = try LT.cxOneHarmonic()
        // At phase 3 packet A's bead is full: A is delivered there, so A is not violated.
        var entries: [RefutationEntry] = Self.oneHarmonicCertificate().entries
        entries[3] = .deadEnd(prefix: [3], constraint: 0)
        let tampered: ProductRefutation = ProductRefutation(domainSizes: [4], entries: entries)
        let error: RefutationError? = Self.refusal(level, tampered)
        #expect(error == RefutationError.notViolated(entry: 3))
        #expect(error?.reasonCode == "vc.refutation.notViolated")
        // The root: the chamber is unassigned, so no packet is judged yet (phase 3 delivers A, phase 1 delivers B).
        for constraint in [0, 1, 2, -1] {
            let root: ProductRefutation = ProductRefutation(domainSizes: [4], entries: [.deadEnd(prefix: [],
                                                                                         constraint: constraint)])
            #expect(Self.refusal(level, root) == RefutationError.notViolated(entry: 0), "root, packet \(constraint)")
        }
    }

    @Test func deadEndHidingASolutionIsRefused() throws {
        var tampered: Int = 0
        for level in [try LT.fxSmall(), try Self.loose()] {
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            var index: Int = -1
            var setting: [Int] = []
            for (position, entry) in certificate.entries.enumerated() {
                if case .solution(let found) = entry {
                    index = position
                    setting = found
                    break
                }
            }
            #expect(index >= 0, "\(level.id): a listed solution")
            if index < 0 { continue }
            for constraint in -1...level.packets.count {
                var entries: [RefutationEntry] = certificate.entries
                entries[index] = .deadEnd(prefix: setting, constraint: constraint)
                let changed: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes,
                                                                   entries: entries)
                #expect(Self.refusal(level, changed) == RefutationError.notViolated(entry: index),
                        "\(level.id): packet \(constraint)")
                tampered += 1
            }
        }
        #expect(tampered >= 7)
    }

    @Test func gapIsRefused() throws {
        var entries: [RefutationEntry] = Self.oneHarmonicCertificate().entries
        entries.remove(at: 1)
        let tampered: ProductRefutation = ProductRefutation(domainSizes: [4], entries: entries)
        let error: RefutationError? = Self.refusal(try LT.cxOneHarmonic(), tampered)
        #expect(error == RefutationError.gap(entry: 1))
        #expect(error?.reasonCode == "vc.refutation.gap")
        let small: Level = try LT.fxSmall()
        guard let certificate = try Self.certificate(small) else {
            Issue.record("no fx-small certificate")
            return
        }
        #expect(certificate.entries.count >= 3)
        if certificate.entries.count < 3 { return }
        var solverEntries: [RefutationEntry] = certificate.entries
        solverEntries.remove(at: 1)
        let solverError: RefutationError? = Self.refusal(
            small, ProductRefutation(domainSizes: certificate.domainSizes, entries: solverEntries))
        #expect(solverError == RefutationError.gap(entry: 1))
    }

    @Test func overlapIsRefused() throws {
        var entries: [RefutationEntry] = Self.oneHarmonicCertificate().entries
        entries.insert(entries[1], at: 2)
        let tampered: ProductRefutation = ProductRefutation(domainSizes: [4], entries: entries)
        let error: RefutationError? = Self.refusal(try LT.cxOneHarmonic(), tampered)
        #expect(error == RefutationError.overlap(entry: 2))
        #expect(error?.reasonCode == "vc.refutation.overlap")
        let small: Level = try LT.fxSmall()
        guard let certificate = try Self.certificate(small) else {
            Issue.record("no fx-small certificate")
            return
        }
        #expect(certificate.entries.count >= 3)
        if certificate.entries.count < 3 { return }
        var solverEntries: [RefutationEntry] = certificate.entries
        solverEntries.insert(solverEntries[1], at: 2)
        let solverError: RefutationError? = Self.refusal(
            small, ProductRefutation(domainSizes: certificate.domainSizes, entries: solverEntries))
        #expect(solverError == RefutationError.overlap(entry: 2))
    }

    @Test func listedSolutionThatDoesNotSolveIsRefused() throws {
        // Counterexample 1 at phase 0: A's bead is dim.
        var entries: [RefutationEntry] = Self.oneHarmonicCertificate().entries
        entries[0] = .solution([0])
        let tampered: ProductRefutation = ProductRefutation(domainSizes: [4], entries: entries)
        let error: RefutationError? = Self.refusal(try LT.cxOneHarmonic(), tampered)
        #expect(error == RefutationError.notSolved(entry: 0))
        #expect(error?.reasonCode == "vc.refutation.notSolved")
        // fx-small: the solver's first dead end expanded into listed settings, none of which solves.
        let small: Level = try LT.fxSmall()
        guard let certificate = try Self.certificate(small) else {
            Issue.record("no fx-small certificate")
            return
        }
        var index: Int = -1
        var prefix: [Int] = []
        for (position, entry) in certificate.entries.enumerated() {
            if case .deadEnd(let found, _) = entry {
                index = position
                prefix = found
                break
            }
        }
        #expect(index >= 0)
        if index < 0 { return }
        var tail: [Int] = []
        for position in prefix.count..<certificate.domainSizes.count { tail.append(certificate.domainSizes[position]) }
        var solverEntries: [RefutationEntry] = certificate.entries
        solverEntries.remove(at: index)
        var insert: Int = index
        for rest in Self.vectors(tail) {
            solverEntries.insert(.solution(prefix + rest), at: insert)
            insert += 1
        }
        let solverError: RefutationError? = Self.refusal(
            small, ProductRefutation(domainSizes: certificate.domainSizes, entries: solverEntries))
        #expect(solverError == RefutationError.notSolved(entry: index))
    }

    // MARK: - Contrast (T-R03G0802-005, SC-R03G0802-005)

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
                // noContrast: every accepted move from the target still solves.
                for move in puzzle.moves(in: found.target) {
                    guard let next = puzzle.apply(move, to: found.target) else { continue }
                    #expect(Crystal.physicalJudge(level, next) == .solved, "\(level.id): \(move) still solves")
                }
                continue
            }
            let listed: [PrismMove] = puzzle.moves(in: found.target)
            #expect(listed.contains(contrast.move), "\(level.id): the contrast is a listed move")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is accepted by apply")
                continue
            }
            let judged: PrismJudgement = Crystal.physicalJudge(level, moved)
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
            if found.moveCount + 1 < level.budget && !level.certifiedImpossible {
                #expect(refused == 0, "\(level.id): every action accepted")
                #expect(play.state.outcome == .failedCommit(contrast.reason), "\(level.id): failed commit")
                failed += 1
            } else {
                #expect(play.state.outcome != .solved, "\(level.id): the contrast never solves")
            }
        }
        #expect(contrasts >= 6)
        #expect(failed >= 5)
    }

    @Test func stillLevelReportsNoContrast() throws {
        let level: Level = try LT.still()
        let result: PrismSolverResult = try Solver.solve(level)
        guard case .trivial(let found) = result else {
            Issue.record("pp-still solves at its start, got \(result)")
            return
        }
        #expect(found.moves.isEmpty)
        #expect(found.moveCount == 0)
        #expect(found.target == level.startSetting)
        #expect(found.contrast == nil, "noContrast")
        #expect(Puzzle(level: level).moves(in: level.startSetting).isEmpty)
        #expect(Replay.verify(level, witness: found), "a commit at the start solves")
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: found) == commitOnly)
    }

    // MARK: - Witness checks (T-R03G0802-005, FR-R03G0802-009)

    @Test func everyWitnessWithinBudgetVerifies() throws {
        var verified: Int = 0
        var levels: [Level] = try Self.solvableLevels()
        levels.append(try Self.small(id: "r03-g08-r-tight", budget: 2))
        levels.append(try Self.small(id: "r03-g08-r-marked", certifiedImpossible: true))
        for level in levels {
            guard let found = try Self.witness(level) else {
                Issue.record("\(level.id): physically solvable")
                continue
            }
            let expected: Bool = found.moveCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            let reached: PrismSetting? = PuzzleReplay.replayed(Puzzle(level: level), moves: found.moves,
                                                               from: level.startSetting)
            #expect(reached == found.target, "\(level.id): the moves reach the target")
        }
        #expect(verified == 7)
    }

    @Test func tamperedWitnessesDoNotVerify() throws {
        var tampered: Int = 0
        for level in try Self.solvableLevels() {
            guard let found = try Self.witness(level), !found.moves.isEmpty,
                  Replay.verify(level, witness: found) else { continue }
            var dropped: [PrismMove] = found.moves
            dropped.removeLast()
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: found.target, moves: dropped)),
                    "\(level.id): one move dropped")
            var first: Int = -1
            for index in 0..<level.chambers.count where level.chambers[index].adjustable && first < 0 {
                first = index
            }
            if first < 0 { continue }
            var target: PrismSetting = found.target
            target.phases[first] = (target.phases[first] + 1) % 4
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: target, moves: found.moves)),
                    "\(level.id): target off by one phase")
            tampered += 1
        }
        #expect(tampered >= 6)
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() throws {
        // fx-small needs 3 moves; with a budget of 2 the play refuses the third.
        let tight: Level = try Self.small(id: "r03-g08-r-tight", budget: 2)
        guard let found = try Self.witness(tight) else {
            Issue.record("r03-g08-r-tight is solvable")
            return
        }
        #expect(found.moveCount == 3)
        #expect(found.moveCount > tight.budget)
        #expect(!Replay.verify(tight, witness: found))
        var play: Play = Play(level: tight)
        var reasons: [PrismRejectReason] = []
        for action in Replay.actions(for: found) {
            if case .failure(let rejection) = play.apply(action) { reasons.append(rejection.reason) }
        }
        let expectedReasons: [PrismRejectReason] = [.budgetExhausted]
        #expect(reasons == expectedReasons)
        #expect(play.state.outcome != .solved)
        let roomy: Level = try Self.small(id: "r03-g08-r-tight", budget: 3)
        #expect(Replay.verify(roomy, witness: found))
    }

    @Test func impossibleMarkedLevelDoesNotVerify() throws {
        let small: Level = try LT.fxSmall()
        guard let found = try Self.witness(small) else {
            Issue.record("fx-small is solvable")
            return
        }
        #expect(Replay.verify(small, witness: found))
        let marked: Level = try Self.small(id: "r03-g08-r-marked", certifiedImpossible: true)
        #expect(!Replay.verify(marked, witness: found))
        var play: Play = Play(level: marked)
        for action in Replay.actions(for: found) { _ = play.apply(action) }
        #expect(play.state.outcome == .impossible)
        guard let markedWitness = try Self.witness(marked) else {
            Issue.record("the marked level is physically solvable")
            return
        }
        #expect(markedWitness.contradictsFlag)
        #expect(!Replay.verify(marked, witness: markedWitness))
    }

    @Test func actionListIsAsStated() throws {
        let level: Level = try LT.fxSmall()
        let moves: [PrismMove] = [Self.h(1, -1), Self.c(0, 1), Self.c(1, -1)]
        let short: PrismWitness = Self.handWitness(target: Self.smallSolution, moves: moves)
        let expected: [Action] = [
            .harmonic(packet: 1, direction: -1, tick: 1), .phase(chamber: 0, direction: 1, tick: 2),
            .phase(chamber: 1, direction: -1, tick: 3), .commit(tick: 4),
        ]
        #expect(Replay.actions(for: short) == expected)
        #expect(Replay.verify(level, witness: short), "c0 wraps from 3 to 0 in one step")
        // Five moves (c0 down 3 → 0 the long way) where three suffice: refused by the count, though the play solves.
        let around: [PrismMove] = [Self.h(1, -1), Self.c(0, -1), Self.c(0, -1), Self.c(0, -1), Self.c(1, -1)]
        let long: PrismWitness = Self.handWitness(target: Self.smallSolution, moves: around)
        #expect(long.moveCount == 5)
        #expect(!Replay.verify(level, witness: long))
        var play: Play = Play(level: level)
        for action in Replay.actions(for: long) { _ = play.apply(action) }
        #expect(play.state.outcome == .solved)
        // No moves: only a commit, of a start that does not solve.
        let none: PrismWitness = Self.handWitness(target: level.startSetting, moves: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: none) == commitOnly)
        #expect(!Replay.verify(level, witness: none))
        // A target that is not a board (phase 4) or has the wrong length never verifies.
        let offBoard: PrismWitness = Self.handWitness(target: PrismSetting(phases: [0, 1, 7], harmonics: [1, 1]),
                                                      moves: moves)
        #expect(!Replay.verify(level, witness: offBoard))
        let short2: PrismWitness = Self.handWitness(target: PrismSetting(phases: [0, 1], harmonics: [1, 1]),
                                                    moves: moves)
        #expect(!Replay.verify(level, witness: short2))
    }

    // MARK: - Replay digest (T-R03G0802-007, FR-R03G0802-010)

    /// The fixed 20 actions on r03-g08-fx-small (start phases (3, 2, 3), B at 2, budget 6; variables B, c0, c1, c2;
    /// only (0, 1, 3) with B at 1 solves). Comments give the phases, B's harmonic and the moves spent; 7 are refused.
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.phase(chamber: 0, direction: 1, tick: 1))       // 0: (0, 2, 3), 2; 1 move
        s.append(.harmonic(packet: 0, direction: 1, tick: 2))     // 1: refused: harmonicLocked
        s.append(.phase(chamber: 2, direction: 1, tick: 2))       // 2: (0, 2, 0), 2; 2
        s.append(.commit(tick: 3))                                // 3: failedCommit
        s.append(.phase(chamber: 1, direction: -1, tick: 3))      // 4: refused: staleTick
        s.append(.phase(chamber: 1, direction: 2, tick: 4))       // 5: refused: badDirection
        s.append(.undo(tick: 4))                                  // 6: (0, 2, 3), 2; 1, open
        s.append(.redo(tick: 5))                                  // 7: (0, 2, 0), 2; 2
        s.append(.undo(tick: 6))                                  // 8: (0, 2, 3), 2; 1
        s.append(.phase(chamber: 1, direction: -1, tick: 7))      // 9: (0, 1, 3), 2; 2
        s.append(.phase(chamber: 7, direction: 1, tick: 8))       // 10: refused: unknownControl
        s.append(.restart(tick: 8))                               // 11: the start, 0 moves
        s.append(.undo(tick: 9))                                  // 12: (0, 1, 3), 2; 2
        s.append(.redo(tick: 10))                                 // 13: the start, 0
        s.append(.undo(tick: 11))                                 // 14: (0, 1, 3), 2; 2
        s.append(.harmonic(packet: 1, direction: -1, tick: 12))   // 15: (0, 1, 3), 1; 3
        s.append(.commit(tick: 13))                               // 16: solved
        s.append(.phase(chamber: 0, direction: 1, tick: 14))      // 17: refused: levelEnded
        s.append(.undo(tick: 15))                                 // 18: refused: levelEnded
        s.append(.commit(tick: 16))                               // 19: refused: levelEnded
        return s
    }

    /// The fingerprints of a fresh play of `level`, then after each action, collected here.
    static func fingerprints(_ level: Level, actions: [Action]) -> [String] {
        var play: Play = Play(level: level)
        var lines: [String] = [play.state.fingerprint]
        for action in actions {
            _ = play.apply(action)
            lines.append(play.state.fingerprint)
        }
        return lines
    }

    @Test func scriptMixesTurnsRefusalsUndoRedoRestartAndCommits() throws {
        let level: Level = try LT.fxSmall()
        let actions: [Action] = Self.script()
        #expect(actions.count == 20)
        var play: Play = Play(level: level)
        var refused: [Int] = []
        var reasons: [PrismRejectReason] = []
        for index in 0..<actions.count {
            if case .failure(let rejection) = play.apply(actions[index]) {
                refused.append(index)
                reasons.append(rejection.reason)
            }
            if index == 3 {
                let committed: PrismSetting = PrismSetting(phases: [0, 2, 0], harmonics: [1, 2])
                #expect(play.state.setting == committed)
                #expect(play.state.moves == 2)
                let judged: PrismJudgement = Crystal.physicalJudge(level, committed)
                #expect(judged != .solved)
                #expect(play.state.outcome == .failedCommit(judged), "the first commit fails")
            }
            if index == 9 {
                #expect(play.state.setting == PrismSetting(phases: [0, 1, 3], harmonics: [1, 2]))
                #expect(play.state.moves == 2)
            }
            if index == 13 {
                #expect(play.state.setting == level.startSetting, "redo of the restart")
                #expect(play.state.moves == 0)
            }
            if index == 16 {
                #expect(play.state.outcome == .solved, "the second commit solves")
            }
        }
        let expectedRefused: [Int] = [1, 4, 5, 10, 17, 18, 19]
        #expect(refused == expectedRefused)
        let expectedReasons: [PrismRejectReason] = [.harmonicLocked, .staleTick, .badDirection, .unknownControl,
                                                    .levelEnded, .levelEnded, .levelEnded]
        #expect(reasons == expectedReasons)
        #expect(play.state.setting == Self.smallSolution)
        #expect(play.state.moves == 3)
        #expect(play.state.outcome == .solved)
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try LT.fxSmall()
        let hash: String = Replay.digest(level, actions: Self.script())
        #expect(hash.count == 64)
        if let pinned = Self.pinnedDigest {
            #expect(hash == pinned, "pinned replay digest")
        } else {
            print("PhasePrismReplayTests pin digest: \(hash)")
            Issue.record("RECORD: pin PhasePrismReplayTests.pinnedDigest = \(hash)")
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
        #expect(lines[2] == lines[1], "refused locked harmonic")
        #expect(lines[5] == lines[4], "refused stale tick")
        #expect(lines[7] == lines[1], "undo back to one move at (0, 2, 3), open")
        #expect(lines[9] == lines[1], "redo, then undo back to the same state")
        #expect(lines[13] == lines[15], "undo after a restart and after a redo of it reach the same state")
        let empty: String = Replay.digest(level, actions: [])
        let emptyExpected: String = StableHash.sha256Hex(Array((Play(level: level).state.fingerprint + "\n").utf8))
        #expect(empty == emptyExpected)
    }

    @Test func digestChangesWithOneAction() throws {
        let level: Level = try LT.fxSmall()
        let actions: [Action] = Self.script()
        let first: String = Replay.digest(level, actions: actions)
        let again: String = Replay.digest(level, actions: actions)
        #expect(again == first)
        var changed: [Action] = actions
        changed[0] = .phase(chamber: 0, direction: -1, tick: 1)
        let changedDigest: String = Replay.digest(level, actions: changed)
        #expect(changedDigest != first)
        var late: [Action] = actions
        late[15] = .harmonic(packet: 1, direction: 1, tick: 12)
        let lateDigest: String = Replay.digest(level, actions: late)
        #expect(lateDigest != first)
    }

    // MARK: - Shared pipeline (T-R03G0802-007, FR-R03G0802-012, SC-R03G0802-007)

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
            let parts: (solution: [PrismMove], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.moves, "\(level.id): solution")
            #expect(parts.shortest == found.moveCount, "\(level.id): shortest")
            #expect(parts.shortest == found.moves.count, "\(level.id): shortest is the move count")
            #expect(parts.explored == found.work, "\(level.id): explored")
            checked += 1
        }
        #expect(checked == 7)
    }
}
