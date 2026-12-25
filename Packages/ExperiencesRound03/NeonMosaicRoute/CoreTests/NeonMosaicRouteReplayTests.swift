// NeonMosaicRouteReplayTests — feature R03-G12-02 T-R03G1202-008 and T-R03G1202-010 (agent C) (User Stories 3, 4
// and 5; FR-R03G1202-009, 010, 012; SC-R03G1202-004, 005, 007; research S6 … S9; analyze amendments U1, U2;
// contracts/neon-mosaic-route-solver.md). The public checks of Neon Mosaic Route's solver output, the replay digest
// and the shared pipeline:
// - Certificates: every certificate of the small levels (the R03-G12-01 fixtures of at most 4,096 arrangements, the
//   `sx-*` levels and the four spec counterexamples) and of r03-g12-cx-parity and nm-cross is accepted by
//   `verifyCertificate`, which returns the count of the solver suite's brute force (`MosaicSolverFixtures`,
//   `physicalJudge` only, never the solver). fx-small, nm-ring and cx-two-orders are unique (1), nm-triad and
//   cx-hamming have 2 solutions, cx-parity, cx-route-forks, cx-pinned-dead, nm-cross, nm-big, cx-fork and cx-revisit
//   none. Refused: wrong domain sizes (size), a dead end that some completion solves (notViolated, at the root and in
//   place of a listed solution under every constraint number), a removed entry (gap), a repeated entry (overlap), and
//   listed solutions that do not solve (notSolved).
// - Contrast: every reported contrast is listed by `moves(in:)` of the target, accepted by `apply`, does not solve,
//   and its judgement equals `physicalJudge` of its arrangement; where witness swaps + 1 ≤ budget and the level is
//   not `certifiedImpossible`, the witness actions, the contrast as one action and a commit give exactly
//   `failedCommit(judgement)`. On fx-small the contrast is r0c2–r1c2 with `stalled(at: 1, covered: 2)`; a small level
//   whose target allows no swap reports none.
// - Witness checks: `verify` is true for every witness within budget; false for a dropped swap, a target off by one
//   swap, a witness needing more swaps than the budget (fx-small with budget 3), a `certifiedImpossible` level and a
//   swap touching a wall (no square id, analyze amendment U1). `actions(for:level:)` gives the stated list.
// - Replay digest: the plan's 20-action list on r03-g12-fx-small (plan.md §Compile and test plan: a pinned tile, a
//   pair that is not adjacent, an unknown square, a stale tick, swaps, undo, redo, a failed commit, restart, a solving
//   commit and two actions after the end) has a pinned digest (RECORD rule) and each action's accept or refusal kind
//   equals the plan's table; the digest equals `FingerprintChain.digest` of the fingerprints collected here; one
//   changed action changes it, a swap named in the other order does not.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness swaps (`FairnessBudget` maxLength = the
//   level budget, analyze amendment U2) gives `valid` with shortest equal to the swap count on every small unflagged
//   level whose witness fits its budget, and with the `.solution` promise on every such level with one shortest
//   list (at least 5); fx-small explores 461 states; cx-two-orders has 2 shortest lists, so the promise fails there.
//   `pipelineParts` gives (swaps, swapCount, work).
//
// Pinning rule (tasks.md): while `pinnedDigest` is "RECORD" the digest test prints the computed digest and records an
// issue (`MosaicFixtures.checkPin`); the lead pins the value after two agreeing host runs.
//
// Levels defined here: fx-small with budget 3 (nm-r-tight; its witness needs 4 swaps) and fx-small marked
// `certifiedImpossible` (nm-r-marked). The brute force and the small levels are the solver suite's
// (`MosaicSolverFixtures`); none is written here. Every name of that enum used here is marked `ASSUMES` at its first
// use (agent D's file is written in parallel). Explicit types, plain loops; no mutating call inside an expectation.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import NeonMosaicRouteCore

@Suite struct NeonMosaicRouteReplayTests {
    typealias Level = NeonMosaicRouteLevel
    typealias Wave = NeonMosaicRouteWave
    typealias Puzzle = NeonMosaicRoutePuzzle
    typealias Play = NeonMosaicRoutePlay
    typealias Action = NeonMosaicRouteAction
    typealias Reason = ActionRejected.Reason
    typealias Replay = NeonMosaicRouteReplay
    typealias Solver = NeonMosaicRouteSolver
    typealias F = MosaicFixtures
    typealias SF = MosaicSolverFixtures

    /// The pinned digest of ``script()`` on r03-g12-fx-small, printed identically by host-core, -r2 and -r3 and pinned
    /// by the lead on 2026-12-25 (T-R03G1202-010); the simulators must reproduce it.
    static let pinnedDigest: String = "8f7d0737de2eb4516a661fa13dfabb833b2b65ceb66ab38cee47141c985806c9"

    /// The most arrangements a small level may have here.
    static let arrangementLimit: Int = 4_096

    // MARK: - Levels

    /// fx-small with another id and budget: its witness needs 4 swaps, so budget 3 refuses the fourth.
    static func tight(budget: Int = 3) throws -> Level {
        try Level(id: "nm-r-tight", rows: 3, columns: 3, delta: 5, source: 0, hues: [0, 5, 3, 1, 8, 4, 10, 6, 11],
                  pinned: [0, 1, 4], budget: budget)
    }

    /// fx-small marked `certifiedImpossible`: physically solvable, but every commit ends `impossible`.
    static func marked() throws -> Level {
        try Level(id: "nm-r-marked", rows: 3, columns: 3, delta: 5, source: 0, hues: [0, 5, 3, 1, 8, 4, 10, 6, 11],
                  pinned: [0, 1, 4], budget: 8, certifiedImpossible: true)
    }

    /// The small levels: the R03-G12-01 fixtures of at most ``arrangementLimit`` arrangements (fx-small, cx-fork,
    /// cx-revisit, nm-ring, nm-triad, nm-big), then the solver suite's `sx-*` levels and the four spec
    /// counterexamples whose ids are not already listed.
    static func smallLevels() throws -> [Level] {
        var result: [Level] = []
        var seen: Set<String> = []
        let fixtures: [Level] = try F.fixtures()
        for index in 0..<fixtures.count where F.arrangementCounts[index] <= Self.arrangementLimit {
            result.append(fixtures[index])
            seen.insert(fixtures[index].id)
        }
        // ASSUMES: MosaicSolverFixtures.smallLevels() throws and returns [NeonMosaicRouteLevel] (the sx-* levels);
        // twoOrders(), hamming(), routeForks() and pinnedDead() each throw and return one level.
        var more: [Level] = try SF.smallLevels()
        more.append(try SF.twoOrders())
        more.append(try SF.hamming())
        more.append(try SF.routeForks())
        more.append(try SF.pinnedDead())
        for level in more where !seen.contains(level.id) {
            result.append(level)
            seen.insert(level.id)
        }
        return result
    }

    // MARK: - Helpers

    /// The number of solving arrangements of `level` by the solver suite's one brute force.
    static func bruteCount(_ level: Level) -> Int {
        // ASSUMES: MosaicSolverFixtures.solutionCount(_:) takes a NeonMosaicRouteLevel, does not throw, and returns
        // the number of distinct arrangements whose physical judgement is solved.
        SF.solutionCount(level)
    }

    /// The domain size of every variable, written out here: the distinct movable start hues, once per movable square.
    static func sizes(_ level: Level) -> [Int] {
        var hues: Set<Int> = []
        for square in level.movableSquares {
            if let value = Wave.hue(level, level.startArrangement, square: square) { hues.insert(value) }
        }
        return Array(repeating: hues.count, count: level.movableSquares.count)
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

    /// The solver's witness (solved or trivial, else nil), certificate (of the witness, a stranded or an unsolvable
    /// result) and whether the result is `stranded`.
    static func outcome(_ level: Level) throws
        -> (witness: MosaicWitness?, certificate: ProductRefutation?, stranded: Bool) {
        let result: MosaicSolverResult = try Solver.solve(level)
        switch result {
        case .solved(let found), .trivial(let found):
            return (witness: found, certificate: found.certificate, stranded: false)
        case .stranded(_, _, _, let certificate):
            return (witness: nil, certificate: certificate, stranded: true)
        case .unsolvable(_, let certificate):
            return (witness: nil, certificate: certificate, stranded: false)
        case .undecided:
            return (witness: nil, certificate: nil, stranded: false)
        }
    }

    /// The solver's witness of `level`, or nil.
    static func witness(_ level: Level) throws -> MosaicWitness? {
        // ASSUMES: MosaicSolverFixtures.witness(_:) takes a MosaicSolverResult, does not throw, and returns the
        // witness of `.solved` and `.trivial`, else nil.
        let result: MosaicSolverResult = try Solver.solve(level)
        return SF.witness(result)
    }

    /// The solver's certificate of `level`, or nil.
    static func certificate(_ level: Level) throws -> ProductRefutation? {
        try outcome(level).certificate
    }

    /// `witness` with its target and swaps replaced, every other field kept.
    static func rebuilt(_ witness: MosaicWitness, target: MosaicArrangement, swaps: [CellPair]) -> MosaicWitness {
        MosaicWitness(target: target, swaps: swaps, solutionCount: witness.solutionCount,
                      searchWork: witness.searchWork, states: witness.states, contrast: witness.contrast,
                      certificate: witness.certificate, contradictsFlag: witness.contradictsFlag)
    }

    /// A hand-made witness of `swaps` to `target` (no contrast, no certificate).
    static func handWitness(target: MosaicArrangement, swaps: [CellPair]) -> MosaicWitness {
        MosaicWitness(target: target, swaps: swaps, solutionCount: 1, searchWork: 1, states: 1, contrast: nil,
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

    /// The index and prefix of the dead end of `certificate` with the longest prefix (the first of them), or nil.
    static func longestDeadEnd(_ certificate: ProductRefutation) -> (index: Int, prefix: [Int])? {
        var best: (index: Int, prefix: [Int])?
        for (position, entry) in certificate.entries.enumerated() {
            guard case .deadEnd(let found, _) = entry else { continue }
            if best == nil || found.count > (best?.prefix.count ?? 0) { best = (index: position, prefix: found) }
        }
        return best
    }

    /// The play action of `swap` at `tick` (the ids of both squares).
    static func action(_ level: Level, _ swap: CellPair, tick: Int) -> Action? {
        guard let first = Wave.squareID(level, square: swap.first),
              let second = Wave.squareID(level, square: swap.second) else { return nil }
        return .swap(first: first, second: second, tick: tick)
    }

    // MARK: - Certificates (T-R03G1202-008, SC-R03G1202-004)

    @Test func certificatesProveTheBruteForceCount() throws {
        var levels: [Level] = try Self.smallLevels()
        levels.append(try F.cxParity())
        levels.append(try F.cross())
        var checked: Int = 0
        var unique: Int = 0
        var multiple: Int = 0
        var none: Int = 0
        for level in levels {
            let expected: Int = Self.bruteCount(level)
            let found: (witness: MosaicWitness?, certificate: ProductRefutation?, stranded: Bool) =
                try Self.outcome(level)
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
            } else if found.stranded {
                #expect(expected >= 1, "\(level.id): stranded only when some arrangement solves")
            } else {
                #expect(expected == 0, "\(level.id): unsolvable only when nothing solves")
            }
            if proven == 0 { none += 1 }
            if proven == 1 { unique += 1 }
            if proven >= 2 { multiple += 1 }
            checked += 1
        }
        // Six R03-G12-01 fixtures, at least 20 sx-* levels, four counterexamples, cx-parity and nm-cross.
        #expect(checked >= 30)
        #expect(unique >= 3)
        #expect(multiple >= 2)
        #expect(none >= 7)
    }

    @Test func uniqueMultipleAndImpossibleLevelsAreProven() throws {
        let cases: [(Level, Int)] = [
            (try F.fxSmall(), 1), (try F.ring(), 1), (try SF.twoOrders(), 1), (try F.triad(), 2),
            (try SF.hamming(), 2), (try F.cxParity(), 0), (try F.cross(), 0), (try SF.routeForks(), 0),
            (try SF.pinnedDead(), 0), (try F.cxFork(), 0), (try F.cxRevisit(), 0), (try F.big(), 0),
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
        // fx-small: variables r0c2, r1c0, r1c2, r2c0, r2c1, r2c2 over the domain 1, 3, 4, 6, 10, 11; the solution
        // 10, 1, 3, 6, 11, 4 is the index vector 4, 0, 1, 3, 5, 2.
        let small: Level = try F.fxSmall()
        let smallCertificate: ProductRefutation? = try Self.certificate(small)
        let smallExpected: [[Int]] = [[4, 0, 1, 3, 5, 2]]
        #expect(smallCertificate?.solutions == smallExpected)
        let smallSizes: [Int] = [6, 6, 6, 6, 6, 6]
        #expect(Self.sizes(small) == smallSizes)
        #expect(Replay.domainSizes(small) == smallSizes)
        // The flag of cx-parity and cx-route-forks is proven honest: a checked certificate with count 0. The swaps of
        // cx-route-forks reach only 3 of its 12 arrangements, so only the certificate proves it.
        for level in [try F.cxParity(), try SF.routeForks()] {
            #expect(level.certifiedImpossible, "\(level.id) carries the flag")
            let result: MosaicSolverResult = try Solver.solve(level)
            guard case .unsolvable(_, let certificate) = result, let proof = certificate else {
                Issue.record("\(level.id) must be unsolvable with a certificate, got \(result)")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, proof)
            #expect(proven == 0, "\(level.id)")
        }
    }

    @Test func wrongDomainSizesAreRefused() throws {
        let small: Level = try F.fxSmall()
        guard let certificate = try Self.certificate(small), let other = try Self.certificate(try F.cxFork()) else {
            Issue.record("no certificate")
            return
        }
        // Another level's certificate (cx-fork: five variables over 0, 6).
        let error: RefutationError? = Self.refusal(small, other)
        if case .size = error {} else { Issue.record("expected a size refusal, got \(String(describing: error))") }
        #expect(error?.reasonCode == "vc.refutation.size")
        // One variable more, and the last variable's domain one shorter.
        let extra: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes + [1],
                                                         entries: certificate.entries)
        if case .size = Self.refusal(small, extra) {} else { Issue.record("expected a size refusal (extra)") }
        var shorter: [Int] = certificate.domainSizes
        shorter[shorter.count - 1] -= 1
        let short: ProductRefutation = ProductRefutation(domainSizes: shorter, entries: certificate.entries)
        if case .size = Self.refusal(small, short) {} else { Issue.record("expected a size refusal (short)") }
        // One variable fewer.
        var fewer: [Int] = certificate.domainSizes
        fewer.removeLast()
        let less: ProductRefutation = ProductRefutation(domainSizes: fewer, entries: certificate.entries)
        if case .size = Self.refusal(small, less) {} else { Issue.record("expected a size refusal (fewer)") }
    }

    @Test func deadEndThatSomeCompletionSolvesIsRefused() throws {
        // The root of fx-small: nothing decided, and the completion 4, 0, 1, 3, 5, 2 solves, so no constraint is
        // violated there (the prefix form is sound).
        let small: Level = try F.fxSmall()
        let sizes: [Int] = Self.sizes(small)
        for constraint in -1...Wave.constraintCount(small) {
            let root: ProductRefutation = ProductRefutation(domainSizes: sizes, entries: [.deadEnd(
                prefix: [], constraint: constraint)])
            let error: RefutationError? = Self.refusal(small, root)
            #expect(error == RefutationError.notViolated(entry: 0), "root, constraint \(constraint)")
            #expect(error?.reasonCode == "vc.refutation.notViolated")
        }
    }

    @Test func deadEndHidingASolutionIsRefused() throws {
        var tampered: Int = 0
        for level in [try F.fxSmall(), try F.triad(), try SF.twoOrders(), try SF.hamming()] {
            guard let certificate = try Self.certificate(level), let listed = Self.firstSolution(certificate) else {
                Issue.record("\(level.id): no certificate with a listed solution")
                continue
            }
            for constraint in -1...Wave.constraintCount(level) {
                var entries: [RefutationEntry] = certificate.entries
                entries[listed.index] = .deadEnd(prefix: listed.values, constraint: constraint)
                let changed: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes,
                                                                   entries: entries)
                #expect(Self.refusal(level, changed) == RefutationError.notViolated(entry: listed.index),
                        "\(level.id): constraint \(constraint)")
                tampered += 1
            }
        }
        // Four levels, constraints −1 … 2.
        #expect(tampered == 16)
    }

    @Test func gapIsRefused() throws {
        var checked: Int = 0
        for level in [try F.fxSmall(), try SF.routeForks(), try SF.hamming()] {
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
        for level in [try F.fxSmall(), try SF.routeForks(), try SF.hamming()] {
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
        // The dead end with the longest prefix expanded into listed vectors, none of which solves (the prefix form
        // is sound, and a full vector outside the multiset builds no arrangement): the first is refused.
        var checked: Int = 0
        for level in [try F.fxSmall(), try SF.routeForks(), try SF.pinnedDead()] {
            guard let certificate = try Self.certificate(level), let dead = Self.longestDeadEnd(certificate) else {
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

    // MARK: - Contrast (T-R03G1202-008, SC-R03G1202-005)

    @Test func contrastIsAFailingSwapWithThePhysicalJudgement() throws {
        var contrasts: Int = 0
        var failed: Int = 0
        var noSwap: Int = 0
        for level in try Self.smallLevels() {
            guard let found = try Self.witness(level) else { continue }
            let puzzle: Puzzle = Puzzle(level: level)
            let listed: [CellPair] = puzzle.moves(in: found.target)
            guard let contrast = found.contrast else {
                // No contrast: the target allows no swap, or every allowed swap from it still solves.
                if listed.isEmpty { noSwap += 1 }
                for swap in listed {
                    guard let next = puzzle.apply(swap, to: found.target) else { continue }
                    #expect(Wave.physicalJudge(level, next) == .solved, "\(level.id): \(swap) still solves")
                }
                continue
            }
            #expect(listed.contains(contrast.swap), "\(level.id): the contrast is a listed swap")
            guard let moved = puzzle.apply(contrast.swap, to: found.target) else {
                Issue.record("\(level.id): the contrast is accepted by apply")
                continue
            }
            let judged: MosaicJudgement = Wave.physicalJudge(level, moved)
            #expect(judged != .solved, "\(level.id): the contrast does not solve")
            #expect(judged == contrast.judgement, "\(level.id): judgement of the physical judge")
            contrasts += 1
            var actions: [Action] = Replay.actions(for: found, level: level)
            actions.removeLast()
            let n: Int = found.swapCount
            guard let step = Self.action(level, contrast.swap, tick: n + 1) else {
                Issue.record("\(level.id): the contrast squares have ids")
                continue
            }
            actions.append(step)
            actions.append(.commit(tick: n + 2))
            var play: Play = Play(level: level)
            var refused: Int = 0
            for action in actions {
                if case .failure = play.apply(action) { refused += 1 }
            }
            if found.swapCount + 1 <= level.budget && !level.certifiedImpossible {
                #expect(refused == 0, "\(level.id): every action accepted")
                #expect(play.outcome == .failedCommit(contrast.judgement), "\(level.id): failed commit")
                failed += 1
            } else if level.certifiedImpossible {
                // A flagged level never ends solved in play, whatever the swaps.
                #expect(play.outcome != .solved, "\(level.id): a flagged level never solves in play")
            } else if found.swapCount == level.budget {
                // The witness spends the whole budget: the contrast swap is refused (budget exhausted), so the
                // commit judges the untouched target, which solves.
                #expect(refused == 1, "\(level.id): only the contrast swap is refused")
                #expect(play.outcome == .solved, "\(level.id): the commit judges the witness target")
            } else {
                // The witness alone needs more swaps than the budget: play is refused before the target.
                #expect(refused >= 2, "\(level.id): the swaps past the budget and the contrast are refused")
                #expect(play.outcome != .solved, "\(level.id): the target is never reached in play")
            }
        }
        // fx-small, nm-ring, nm-triad, cx-two-orders and cx-hamming at least have a contrast; the sx-* level whose
        // target allows no swap (one movable tile) reports none.
        #expect(contrasts >= 3)
        #expect(failed >= 3)
        #expect(noSwap >= 1, "a small level whose target allows no swap")
    }

    @Test func smallFixtureContrastIsTopRightDown() throws {
        let level: Level = try F.fxSmall()
        guard let found = try Self.witness(level), let contrast = found.contrast else {
            Issue.record("fx-small has a witness with a contrast")
            return
        }
        #expect(found.target == F.fxSolution)
        #expect(contrast.swap == CellPair(first: 2, second: 5), "r0c2–r1c2, the first allowed swap of the target")
        #expect(contrast.judgement == MosaicJudgement.stalled(at: 1, covered: 2))
        let moved: MosaicArrangement = MosaicArrangement(hues: [0, 5, 3, 1, 8, 10, 6, 11, 4])
        #expect(Puzzle(level: level).apply(contrast.swap, to: found.target) == moved, "0 5 3 / 1 8 10 / 6 11 4")
        var actions: [Action] = Replay.actions(for: found, level: level)
        actions.removeLast()
        actions.append(.swap(first: "r0c2", second: "r1c2", tick: 5))
        actions.append(.commit(tick: 6))
        var play: Play = Play(level: level)
        var refused: Int = 0
        for action in actions {
            if case .failure = play.apply(action) { refused += 1 }
        }
        #expect(refused == 0)
        #expect(play.outcome == .failedCommit(.stalled(at: 1, covered: 2)))
        #expect(play.moves == 5)
        #expect(play.arrangement == moved)
    }

    // MARK: - Witness checks (T-R03G1202-008, FR-R03G1202-009)

    @Test func everyWitnessWithinBudgetVerifies() throws {
        var verified: Int = 0
        var levels: [Level] = try Self.smallLevels()
        levels.append(try Self.tight())
        levels.append(try Self.marked())
        for level in levels {
            guard let found = try Self.witness(level) else { continue }
            let expected: Bool = found.swapCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            let reached: MosaicArrangement? = PuzzleReplay.replayed(Puzzle(level: level), moves: found.swaps,
                                                                    from: level.startArrangement)
            #expect(reached == found.target, "\(level.id): the swaps reach the target")
            #expect(Puzzle(level: level).isBoard(found.target), "\(level.id): the target is a board")
            #expect(found.swapCount == found.swaps.count, "\(level.id): swap count")
        }
        // fx-small, nm-ring, nm-triad, cx-two-orders, cx-hamming and the solvable sx-* levels at least.
        #expect(verified >= 5)
    }

    @Test func tamperedWitnessesDoNotVerify() throws {
        var dropped: Int = 0
        var shifted: Int = 0
        for level in try Self.smallLevels() {
            guard let found = try Self.witness(level), Replay.verify(level, witness: found) else { continue }
            if !found.swaps.isEmpty {
                var shorter: [CellPair] = found.swaps
                shorter.removeLast()
                #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: found.target, swaps: shorter)),
                        "\(level.id): one swap dropped")
                dropped += 1
            }
            let puzzle: Puzzle = Puzzle(level: level)
            guard let first = puzzle.moves(in: found.target).first,
                  let other = puzzle.apply(first, to: found.target) else { continue }
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: other, swaps: found.swaps)),
                    "\(level.id): target off by one swap")
            shifted += 1
        }
        #expect(dropped >= 3)
        #expect(shifted >= 3)
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() throws {
        // fx-small needs 4 swaps; with a budget of 3 the play refuses the fourth.
        let tight: Level = try Self.tight()
        guard let found = try Self.witness(tight) else {
            Issue.record("nm-r-tight is solvable")
            return
        }
        #expect(found.swapCount == 4)
        #expect(found.swapCount > tight.budget)
        #expect(!Replay.verify(tight, witness: found))
        let reached: MosaicArrangement? = PuzzleReplay.replayed(Puzzle(level: tight), moves: found.swaps,
                                                                from: tight.startArrangement)
        #expect(reached == found.target, "the puzzle check still holds")
        var play: Play = Play(level: tight)
        var reasons: [Reason] = []
        for action in Replay.actions(for: found, level: tight) {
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
        for action in Replay.actions(for: found, level: marked) { _ = play.apply(action) }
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
        let short: MosaicWitness = Self.handWitness(target: F.fxSolution, swaps: F.fxWitness)
        let expected: [Action] = [
            .swap(first: "r2c0", second: "r2c1", tick: 1), .swap(first: "r2c1", second: "r2c2", tick: 2),
            .swap(first: "r1c2", second: "r2c2", tick: 3), .swap(first: "r0c2", second: "r1c2", tick: 4),
            .commit(tick: 5),
        ]
        #expect(Replay.actions(for: short, level: level) == expected)
        #expect(Replay.verify(level, witness: short))
        if let found = try Self.witness(level) {
            #expect(found.swaps == F.fxWitness, "the solver's witness (acceptance scenario)")
            #expect(Replay.actions(for: found, level: level) == expected)
        } else {
            Issue.record("fx-small is solvable")
        }
        // No swaps: only a commit, of a start that does not solve.
        let none: MosaicWitness = Self.handWitness(target: level.startArrangement, swaps: [])
        let commitOnly: [Action] = [.commit(tick: 1)]
        #expect(Replay.actions(for: none, level: level) == commitOnly)
        #expect(!Replay.verify(level, witness: none))
        // A target that is not a board (a pinned tile moved; a hue outside the movable multiset; a wrong length)
        // never verifies.
        let movedPin: MosaicWitness = Self.handWitness(
            target: MosaicArrangement(hues: [5, 0, 10, 1, 8, 3, 6, 11, 4]), swaps: F.fxWitness)
        #expect(!Replay.verify(level, witness: movedPin))
        let foreign: MosaicWitness = Self.handWitness(
            target: MosaicArrangement(hues: [0, 5, 10, 1, 8, 3, 6, 11, 7]), swaps: F.fxWitness)
        #expect(!Replay.verify(level, witness: foreign))
        let shortTarget: MosaicWitness = Self.handWitness(
            target: MosaicArrangement(hues: [0, 5, 10, 1, 8, 3, 6, 11]), swaps: F.fxWitness)
        #expect(!Replay.verify(level, witness: shortTarget))
    }

    @Test func swapWithoutSquareIDIsNeverEmitted() throws {
        // nm-ring walls squares 5 and 6: a swap r1c0–(wall r1c1) has no id for its second square (amendment U1).
        let ring: Level = try F.ring()
        #expect(Wave.squareID(ring, square: 5) == nil)
        let walled: MosaicWitness = Self.handWitness(target: F.ringSolution, swaps: [CellPair(first: 4, second: 5)])
        let commitOnly: [Action] = [.commit(tick: 2)]
        #expect(Replay.actions(for: walled, level: ring) == commitOnly, "the swap is dropped, the commit keeps n + 1")
        #expect(!Replay.verify(ring, witness: walled))
        // The ring's own witness, with a wall swap appended, is refused although its other swaps reach the target.
        guard let found = try Self.witness(ring) else {
            Issue.record("nm-ring is solvable")
            return
        }
        #expect(Replay.verify(ring, witness: found))
        let tail: MosaicWitness = Self.rebuilt(found, target: found.target,
                                               swaps: found.swaps + [CellPair(first: 4, second: 5)])
        #expect(!Replay.verify(ring, witness: tail))
        // Off the board: square 99.
        let off: MosaicWitness = Self.handWitness(target: F.ringSolution, swaps: [CellPair(first: 11, second: 99)])
        #expect(!Replay.verify(ring, witness: off))
    }

    // MARK: - Replay digest (T-R03G1202-010, FR-R03G1202-010)

    /// The plan's 20 actions on r03-g12-fx-small (budget 8, start 0 5 3 / 1 8 4 / 10 6 11, pinned r0c0, r0c1, r1c1;
    /// only 0 5 10 / 1 8 3 / 6 11 4 solves). Comments give the hues after the action and the moves spent.
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.swap(first: "r0c0", second: "r0c1", tick: 1)) // 0: refused: pinnedTile
        s.append(.swap(first: "r0c2", second: "r2c2", tick: 2)) // 1: refused: notAdjacent
        s.append(.swap(first: "r9c9", second: "r0c2", tick: 3)) // 2: refused: unknownSquare
        s.append(.swap(first: "r2c0", second: "r2c1", tick: 4)) // 3: 0 5 3 / 1 8 4 / 6 10 11; 1 move
        s.append(.swap(first: "r2c1", second: "r2c2", tick: 4)) // 4: refused: staleTick
        s.append(.undo(tick: 5))                                 // 5: the start; 0
        s.append(.redo(tick: 6))                                 // 6: 0 5 3 / 1 8 4 / 6 10 11; 1
        s.append(.commit(tick: 7))                               // 7: failedCommit stalled:1,2, open
        s.append(.restart(tick: 8))                              // 8: the start; 0
        s.append(.swap(first: "r1c0", second: "r2c0", tick: 9)) // 9: 0 5 3 / 10 8 4 / 1 6 11; 1
        s.append(.undo(tick: 10))                                // 10: the start; 0
        s.append(.swap(first: "r2c0", second: "r2c1", tick: 11)) // 11: 0 5 3 / 1 8 4 / 6 10 11; 1
        s.append(.swap(first: "r2c1", second: "r2c2", tick: 12)) // 12: 0 5 3 / 1 8 4 / 6 11 10; 2
        s.append(.swap(first: "r1c2", second: "r2c2", tick: 13)) // 13: 0 5 3 / 1 8 10 / 6 11 4; 3
        s.append(.swap(first: "r0c2", second: "r1c2", tick: 14)) // 14: 0 5 10 / 1 8 3 / 6 11 4; 4
        s.append(.undo(tick: 15))                                // 15: 0 5 3 / 1 8 10 / 6 11 4; 3
        s.append(.redo(tick: 16))                                // 16: 0 5 10 / 1 8 3 / 6 11 4; 4
        s.append(.commit(tick: 17))                              // 17: solved
        s.append(.swap(first: "r2c0", second: "r2c1", tick: 18)) // 18: refused: levelEnded
        s.append(.undo(tick: 19))                                // 19: refused: levelEnded
        return s
    }

    /// The plan's expected kind of each action of ``script()``: `accepted`, `failedCommit`, `solved`, or the
    /// refusal reason's raw value.
    static let expectedKinds: [String] = [
        "pinnedTile", "notAdjacent", "unknownSquare", "accepted", "staleTick", "accepted", "accepted", "failedCommit",
        "accepted", "accepted", "accepted", "accepted", "accepted", "accepted", "accepted", "accepted", "accepted",
        "solved", "levelEnded", "levelEnded",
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
        let oneSwap: MosaicArrangement = MosaicArrangement(hues: [0, 5, 3, 1, 8, 4, 6, 10, 11])
        let sideSwap: MosaicArrangement = MosaicArrangement(hues: [0, 5, 3, 10, 8, 4, 1, 6, 11])
        let threeSwaps: MosaicArrangement = MosaicArrangement(hues: [0, 5, 3, 1, 8, 10, 6, 11, 4])
        for index in 0..<actions.count {
            let result: Result<Play.Outcome, ActionRejected> = play.apply(actions[index])
            kinds.append(Self.kind(result))
            if index == 3 || index == 6 {
                #expect(play.arrangement == oneSwap, "after action \(index + 1)")
                #expect(play.moves == 1)
            }
            if index == 5 || index == 8 || index == 10 {
                #expect(play.arrangement == level.startArrangement, "after action \(index + 1)")
                #expect(play.moves == 0)
            }
            if index == 7 {
                #expect(play.outcome == .failedCommit(.stalled(at: 1, covered: 2)), "the first commit fails")
                #expect(!play.outcome.hasEnded)
                #expect(play.arrangement == oneSwap)
                #expect(play.moves == 1)
            }
            if index == 9 {
                #expect(play.arrangement == sideSwap)
                #expect(play.moves == 1)
            }
            if index == 13 || index == 15 {
                #expect(play.arrangement == threeSwaps, "after action \(index + 1)")
                #expect(play.moves == 3)
            }
            if index == 14 || index == 16 {
                #expect(play.arrangement == F.fxSolution, "after action \(index + 1)")
                #expect(play.moves == 4)
            }
        }
        #expect(kinds == Self.expectedKinds)
        #expect(play.arrangement == F.fxSolution)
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
        #expect(chain.count == 21)
        #expect(value == chain.digest)
        #expect(value == StableHash.sha256Hex(Array(text.utf8)))
        // lines[i + 1] follows action i. A refused action repeats the line before it (the fingerprint excludes the
        // last tick).
        #expect(lines[1] == lines[0], "refused pinned tile")
        #expect(lines[2] == lines[0], "refused pair that is not adjacent")
        #expect(lines[3] == lines[0], "refused unknown square")
        #expect(lines[4] != lines[0], "an accepted swap")
        #expect(lines[5] == lines[4], "refused stale tick")
        #expect(lines[6] == lines[0], "undo back to the start")
        #expect(lines[7] == lines[4], "redo to the one swap")
        #expect(lines[8] != lines[7], "the failed commit changes the outcome")
        #expect(lines[9] == lines[0], "restart is the start")
        #expect(lines[10] != lines[0], "another accepted swap")
        #expect(lines[11] == lines[0], "undo back to the start")
        #expect(lines[12] == lines[4], "the same swap after a restart reaches the same state")
        #expect(lines[16] == lines[14], "undo to three swaps")
        #expect(lines[17] == lines[15], "redo to the solution")
        #expect(lines[18] != lines[17], "the solving commit changes the outcome")
        #expect(lines[19] == lines[18], "refused after the end")
        #expect(lines[20] == lines[18], "nothing changes after the level ends")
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
        changed[3] = .swap(first: "r1c0", second: "r2c0", tick: 4)
        let changedDigest: String = Replay.digest(level, actions: changed)
        #expect(changedDigest != first)
        var late: [Action] = actions
        late[9] = .swap(first: "r1c2", second: "r2c2", tick: 9)
        let lateDigest: String = Replay.digest(level, actions: late)
        #expect(lateDigest != first)
        // A swap named in the other order is the same action (the play normalizes the pair).
        var reversed: [Action] = actions
        reversed[3] = .swap(first: "r2c1", second: "r2c0", tick: 4)
        let reversedDigest: String = Replay.digest(level, actions: reversed)
        #expect(reversedDigest == first)
    }

    // MARK: - Shared pipeline (T-R03G1202-010, FR-R03G1202-012, SC-R03G1202-007)

    /// The certificate of `PuzzleValidator.certify` for `level` with the start, `swaps` and `uniqueness`, under a
    /// `FairnessBudget` of maxLength = the level budget (minLength 1, the largest branching and node bounds).
    static func certify(_ level: Level, swaps: [CellPair], uniqueness: PuzzleUniqueness) throws
        -> PuzzleCertificate {
        let rules: Puzzle = Puzzle(level: level)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: level.budget,
                                                        maxBranching: FairnessBudget.maxBranching,
                                                        nodeBudget: FairnessBudget.maxNodes)
        let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
            rulesID: rules.rulesID, start: level.startArrangement, solution: swaps, uniqueness: uniqueness,
            budget: budget)
        return PuzzleValidator.certify(stored, rules: rules)
    }

    @Test func certifyAgreesWithWitnesses() throws {
        var agreed: Int = 0
        var eligible: Int = 0
        var uniqueShortest: Int = 0
        for level in try Self.smallLevels() {
            guard !level.certifiedImpossible, let found = try Self.witness(level), found.swapCount >= 1,
                  found.swapCount <= level.budget else { continue }
            eligible += 1
            let open: PuzzleCertificate = try Self.certify(level, swaps: found.swaps, uniqueness: .none)
            #expect(open.verdict == .valid, "\(level.id): verdict")
            #expect(open.shortest == found.swapCount, "\(level.id): shortest")
            if open.verdict == .valid && open.shortest == found.swapCount { agreed += 1 }
            guard open.shortestPaths == 1 else { continue }
            // One shortest list: the witness is it, and the `.solution` promise holds.
            let promised: PuzzleCertificate = try Self.certify(level, swaps: found.swaps, uniqueness: .solution)
            #expect(promised.verdict == .valid, "\(level.id): unique shortest list")
            #expect(promised.shortest == found.swapCount, "\(level.id): shortest (promise)")
            if promised.verdict == .valid && promised.shortest == found.swapCount { uniqueShortest += 1 }
        }
        #expect(agreed == eligible, "every small unflagged level whose witness fits its budget")
        #expect(uniqueShortest >= 5)
        // fx-small (analyze amendment U2): explored 461, shortest 4, one solved state, one shortest list, at most 5
        // swaps per state.
        let small: Level = try F.fxSmall()
        let fixture: PuzzleCertificate = try Self.certify(small, swaps: F.fxWitness, uniqueness: .solution)
        let expected: PuzzleCertificate = PuzzleCertificate(verdict: .valid, explored: 461, shortest: 4,
                                                            solvedStates: 1, shortestPaths: 1, maxBranching: 5)
        #expect(fixture == expected)
        // cx-two-orders: one solving arrangement but two commuting shortest orders, so a unique-path promise fails.
        let twoOrders: Level = try SF.twoOrders()
        guard let found = try Self.witness(twoOrders) else {
            Issue.record("cx-two-orders is solvable")
            return
        }
        #expect(found.isUnique)
        let plain: PuzzleCertificate = try Self.certify(twoOrders, swaps: found.swaps, uniqueness: .none)
        #expect(plain.verdict == .valid)
        #expect(plain.shortest == 2)
        #expect(plain.shortestPaths == 2)
        let promise: PuzzleCertificate = try Self.certify(twoOrders, swaps: found.swaps, uniqueness: .solution)
        #expect(promise.verdict == .notUnique)
    }

    @Test func pipelinePartsCarrySwapsCountAndWork() throws {
        var checked: Int = 0
        for level in try Self.smallLevels() {
            guard let found = try Self.witness(level) else { continue }
            let parts: (solution: [CellPair], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.swaps, "\(level.id): solution")
            #expect(parts.shortest == found.swapCount, "\(level.id): shortest")
            #expect(parts.shortest == found.swaps.count, "\(level.id): shortest is the swap count")
            #expect(parts.explored == found.work, "\(level.id): explored")
            #expect(found.work == found.searchWork + found.states, "\(level.id): work")
            checked += 1
        }
        #expect(checked >= 5)
        // fx-small: the 4-swap witness, search work 313 and 93 states (spec §Model predictions).
        guard let small = try Self.witness(try F.fxSmall()) else {
            Issue.record("fx-small is solvable")
            return
        }
        let parts: (solution: [CellPair], shortest: Int, explored: Int) = Replay.pipelineParts(small)
        #expect(parts.solution == F.fxWitness)
        #expect(parts.shortest == 4)
        #expect(parts.explored == 406)
    }
}
