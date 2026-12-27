// GeodeLocksmithOracleTests — feature R03-G25-03 T-R03G2503-035 (agent C) (User Story 3; FR-R03G2503-006;
// SC-R03G2503-002; research D6; contracts/compiler.md §Tests). Oracles over the stored catalog, one case per band.
// None calls the compiler, its opening counter, its acceptance or the solver.
//
// Two kinds of oracle, kept apart:
//   - Without the kernel. `GeodeLocksmithSolverFixtures.plainCount` judges every state of the free coordinates with
//     the tests' own evaluation (`GeodeLocksmithPlain`: a literal normal table, its own sixth-turn arithmetic and its
//     own inequality). ``GeodeLocksmithOracleTests/plainDistance(_:to:)`` adds up the ring and line distances by hand:
//     no sequence of single steps is shorter.
//   - Over the committed rules. `GeodeLocksmithSolverFixtures.breadthFirst` and `PuzzleValidator.certify` are two
//     separate searches of the shared package over `GeodeLocksmithPuzzle`. They judge with the committed geode, so
//     they prove the shortest length under the rules that a player meets, not the judgement itself.
//
// Seconds and the largest explored counts are printed (`PROBE oracle-seconds`, `PROBE oracle-explored-max`), never
// asserted: the model counts discovered states at another point of its search (research D6).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GeodeLocksmithCore

/// The oracle suite.
@Suite struct GeodeLocksmithOracleTests {
    typealias Entry = GeodeLocksmithCurriculumEntry
    typealias Level = GeodeLocksmithLevel
    typealias State = GeodeLocksmithState
    typealias Fixtures = GeodeLocksmithSolverFixtures

    /// The most states a search may discover: 6 · 7 · 6³.
    static let stateBound: Int = 9_072
    /// The most moves a state offers: two per free ring, two cut turns and two cut shifts.
    static let branching: Int = 10

    /// The certificate of `solution` from the level's start with one promised goal and a longest length of
    /// `solution.count`; nil with an issue when the input is refused.
    static func certificate(_ level: Level, solution: [GeodeLocksmithEdit]) -> PuzzleCertificate? {
        let puzzle: GeodeLocksmithPuzzle = GeodeLocksmithPuzzle(level: level)
        do {
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: solution.count,
                                                            maxBranching: branching, nodeBudget: stateBound)
            let input: PuzzleLevel<GeodeLocksmithPuzzle> = try PuzzleLevel<GeodeLocksmithPuzzle>(
                rulesID: puzzle.rulesID, start: level.startState, solution: solution, uniqueness: .goal,
                budget: budget)
            return PuzzleValidator.certify(input, rules: puzzle)
        } catch {
            Issue.record("\(level.id): the certification input is refused: \(error)")
            return nil
        }
    }

    /// Whether `certificate` is valid with one solved state at the shortest length `moves`.
    static func proves(_ certificate: PuzzleCertificate?, moves: Int) -> Bool {
        guard let certificate else { return false }
        return certificate.verdict == .valid && certificate.solvedStates == 1 && certificate.shortest == moves
    }

    /// The steps from the level's start to `target`, by hand: per ring and for the normal the shorter way round a ring
    /// of six, for the offset the plain difference.
    static func plainDistance(_ level: Level, to target: State) -> Int {
        var total: Int = abs(level.cutOffset - target.cutOffset)
        var pairs: [[Int]] = [[level.cutNormal, target.cutNormal]]
        for ring in 0..<min(level.turns.count, target.turns.count) {
            pairs.append([level.turns[ring], target.turns[ring]])
        }
        for pair in pairs {
            let apart: Int = abs(pair[0] - pair[1])
            total += min(apart, 6 - apart)
        }
        return total
    }

    /// FR-R03G2503-006, SC-R03G2503-002: for every entry of the band the plain count is 1 and the stored target is the
    /// state that opens; the breadth-first search reaches it in exactly the stored number of moves, the distance by
    /// hand; `PuzzleValidator.certify` finds one solved state at that distance.
    @Test(arguments: 0..<5)
    func plainOraclesAndCertifyAgree(band: Int) throws {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let entries: [Entry] = try GeodeLocksmithCurriculumTests.storedBand(band)
        var foundMost: Int = 0
        var certifiedMost: Int = 0
        var proven: Int = 0
        for entry in entries {
            let level: Level = entry.level
            let id: String = level.id
            let count: Int = entry.moves.count
            try #require(count >= 1, "\(id) has no move")
            #expect(entry.moveCount == count, "\(id): moveCount \(entry.moveCount)")
            // Without the kernel.
            let plain: Int = Fixtures.plainCount(level)
            let verdict: String = GeodeLocksmithPlain.judgeText(level, entry.target)
            let distance: Int = Self.plainDistance(level, to: entry.target)
            #expect(plain == 1, "\(id): plain count \(plain)")
            #expect(verdict == "solved", "\(id): the stored target reads \(verdict)")
            #expect(distance == count, "\(id): distance \(distance), moves \(count)")
            // Over the committed rules.
            let found: (length: Int, target: State, explored: Int)? = Fixtures.breadthFirst(level)
            #expect(found?.length == count, "\(id): depth \(String(describing: found?.length)), moves \(count)")
            #expect(found?.target == entry.target, "\(id): the search ends at \(found?.target.line ?? "nothing")")
            foundMost = max(foundMost, found?.explored ?? 0)
            let certified: PuzzleCertificate? = Self.certificate(level, solution: entry.moves)
            #expect(Self.proves(certified, moves: count), "\(id): certificate \(String(describing: certified))")
            certifiedMost = max(certifiedMost, certified?.explored ?? 0)
            let plainAgrees: Bool = plain == 1 && verdict == "solved" && distance == count
            let searchAgrees: Bool = found?.length == count && found?.target == entry.target
            if plainAgrees && searchAgrees && Self.proves(certified, moves: count) { proven += 1 }
        }
        let elapsed: String = GeodeLocksmithCurriculumTests.seconds(clock.now - started)
        #expect(proven == 20, "band \(band): \(proven) entries proven")
        print("PROBE oracle-explored-max band \(band) breadth-first \(foundMost) certify \(certifiedMost)")
        print("PROBE oracle-seconds band \(band) proven \(proven) seconds \(elapsed)")
    }

    /// The oracles can say no: `r03-g25-tight` opens at two states, so its plain count is 2 and its certificate is not
    /// a proof; `r03-g25-cx-cleave` never opens, so the count is 0 and the breadth-first search finds nothing.
    @Test func oraclesRefuseOtherCounts() throws {
        let twice: Level = try GeodeLocksmithFixtures.tight()
        #expect(Fixtures.plainCount(twice) == 2)
        let opening: State = GeodeLocksmithFixtures.state("12/0/1")
        #expect(GeodeLocksmithPlain.judgeText(twice, opening) == "solved")
        #expect(Self.plainDistance(twice, to: opening) == 1)
        // One step to 12/0/1, then the shift to 12/0/0 and back: long enough for the search to meet both openings.
        var detour: [GeodeLocksmithEdit] = [.turnRing(ring: 1, step: -1)]
        detour.append(.shiftCut(step: -1))
        detour.append(.shiftCut(step: 1))
        let certified: PuzzleCertificate? = Self.certificate(twice, solution: detour)
        #expect(certified?.verdict == .notUnique, "\(String(describing: certified))")
        #expect(!Self.proves(certified, moves: 1))
        let never: Level = try GeodeLocksmithFixtures.cxCleave()
        #expect(Fixtures.plainCount(never) == 0)
        #expect(Fixtures.breadthFirst(never) == nil)
    }
}
