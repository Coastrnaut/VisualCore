// TimeLockLabyrinthOracleTests — feature R03-G20-03 T-R03G2003-022 (agent G) (User Story 3; FR-R03G2003-006;
// SC-R03G2003-002; spec Q10, Q11; research D5, D6; contracts/curriculum.md §Tests). Independent oracles over the
// stored catalog and a committed control:
// - Plain oracles and the shared pipeline, one case per `ProofRange` (bands 0 … 3 whole, band 4 in four ranges of
//   four slots and 16…17, 18…19; research D5: 16…19 took 12.8 s serially, 32 … 39 s under parallel runs). For
//   every stored entry of the range (catalog position 20 · band + slot): the plain count
//   (`LabyrinthSolverFixtures.plainCount`, the plain judgement over every pattern set, at most 32,768) is 1
//   and the stored target is the one that escapes (`LabyrinthFixtures.plainJudge`);
//   the plain breadth-first depth (`TimeLockLabyrinthSolverTests.plainNearestDepth`) equals the move count;
//   `PuzzleValidator.certify` of the stored toggles with the `.goal` promise and `FairnessBudget(minLength: 1,
//   maxLength: moves, maxBranching: 48, nodeBudget: FairnessBudget.maxNodes)` is `.valid` with one solved state and
//   shortest = moves. The largest explored-state count of the range is printed (`PROBE oracle-explored-max`).
// - A control on the committed `LabyrinthSolverFixtures.cxFlag()`: the plain oracles ignore the certified flag and
//   read one escaping pattern set one toggle away (the R03-G20-02 model row "g0 s2;1").
//
// Seconds per case are printed (`PROBE oracle-seconds`), never asserted; each case is meant
// to stay under 30 s on the host and the suite under 60 s in the mirror log. The stored catalog is agent D's
// `TimeLockLabyrinthCurriculumTests.stored` (decoded once per process) and the ranges its `proofRanges`; each
// cross-file name is used in one adapter below so a rename is one line. Explicit types, plain loops, no nested
// literals; a plain `catch` around every typed-throws call; no random source; the clock only for printed seconds.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import TimeLockLabyrinthCore

@Suite struct TimeLockLabyrinthOracleTests {
    typealias Level = TimeLockLabyrinthLevel
    typealias Entry = LabyrinthCurriculumEntry
    typealias Puzzle = TimeLockLabyrinthPuzzle
    typealias Compiler = TimeLockLabyrinthCompiler

    /// The largest branching the certification allows: 48 = 6 · 8, the most toggles a level lists (spec).
    static let maxBranching: Int = 48
    /// The catalog entries per band.
    static let perBand: Int = 20

    // MARK: Adapters (one line per cross-file name)

    /// The stored catalog's entries (agent D's `stored`, the resource decoded once per process).
    static func storedEntries() throws -> [Entry] {
        try TimeLockLabyrinthCurriculumTests.stored.get().entries
    }

    /// The stored entries of `range` in catalog order (position 20 · band + slot).
    static func entries(of range: ProofRange) throws -> [Entry] {
        let all: [Entry] = try storedEntries()
        let lower: Int = perBand * range.band + range.slots.lowerBound
        let upper: Int = perBand * range.band + range.slots.upperBound
        try #require(lower >= 0 && upper < all.count, "the catalog has \(all.count) entries")
        var result: [Entry] = []
        for index in lower...upper {
            let entry: Entry = all[index]
            #expect(entry.index == index, "position \(index)")
            #expect(entry.band == range.band, "position \(index): band")
            result.append(entry)
        }
        return result
    }

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    /// `PuzzleValidator.certify` of `entry`'s stored toggles from its start, with the `.goal` promise and depth =
    /// moves; nil (an issue recorded) when the budget or the puzzle level is refused.
    static func certificate(_ entry: Entry) -> PuzzleCertificate? {
        let rules: Puzzle = Puzzle(level: entry.level)
        do {
            let budget: FairnessBudget = try FairnessBudget(
                minLength: 1, maxLength: entry.moveCount, maxBranching: maxBranching,
                nodeBudget: FairnessBudget.maxNodes)
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                rulesID: rules.rulesID, start: entry.level.startPatterns, solution: entry.moves, uniqueness: .goal,
                budget: budget)
            return PuzzleValidator.certify(level, rules: rules)
        } catch {
            Issue.record("\(entry.level.id): the certification input is refused: \(error)")
            return nil
        }
    }

    // MARK: Plain oracles and certify (FR-R03G2003-006, SC-R03G2003-002)

    @Test(arguments: TimeLockLabyrinthCurriculumTests.proofRanges)
    func plainOraclesAndCertifyAgree(range: ProofRange) throws {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let entries: [Entry] = try Self.entries(of: range)
        #expect(entries.count == range.slots.count)
        var exploredMax: Int = 0
        var proven: Int = 0
        for entry in entries {
            let level: Level = entry.level
            let id: String = level.id
            #expect(entry.moveCount == entry.moves.count, "\(id): move count")
            let count: Int = LabyrinthSolverFixtures.plainCount(level)
            #expect(count == 1, "\(id): plain count")
            let target: String = LabyrinthFixtures.plainJudge(level, entry.target)
            #expect(target.hasPrefix("escaped:"), "\(id): the stored target escapes (\(target))")
            let depth: Int? = TimeLockLabyrinthSolverTests.plainNearestDepth(level)
            #expect(depth == entry.moveCount, "\(id): plain depth")
            guard let certified = Self.certificate(entry) else { continue }
            #expect(certified.verdict == .valid, "\(id): verdict \(certified.verdict)")
            #expect(certified.solvedStates == 1, "\(id): one solved state")
            #expect(certified.shortest == entry.moveCount, "\(id): shortest")
            exploredMax = max(exploredMax, certified.explored)
            let agrees: Bool = count == 1 && target.hasPrefix("escaped:") && depth == entry.moveCount
                && certified.verdict == .valid && certified.solvedStates == 1
                && certified.shortest == entry.moveCount
            if agrees { proven += 1 }
        }
        #expect(proven == range.slots.count, "\(range.testDescription): proven entries")
        print("PROBE oracle-explored-max \(exploredMax) \(range.testDescription)")
        print("PROBE oracle-seconds \(Self.seconds(clock.now - started)) \(range.testDescription)")
    }

    // MARK: Control on a committed fixture

    @Test func plainOraclesReadTheFlaggedFixture() {
        let level: Level
        do {
            level = try LabyrinthSolverFixtures.cxFlag()
        } catch {
            Issue.record("cx-flag does not build: \(error)")
            return
        }
        #expect(level.certifiedImpossible)
        #expect(LabyrinthSolverFixtures.plainCount(level) == 1)
        #expect(TimeLockLabyrinthSolverTests.plainNearestDepth(level) == 1)
    }
}
