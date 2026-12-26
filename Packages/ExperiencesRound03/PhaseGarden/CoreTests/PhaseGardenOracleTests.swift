// PhaseGardenOracleTests — feature R03-G21-03 T-R03G2103-024 (agent G) (User Story 3; FR-R03G2103-006;
// SC-R03G2103-002; research D6; contracts/curriculum.md §Tests; analyze A1, A10). Independent oracles over the
// stored catalog, one case per `ProofRange` (bands 0 … 3 whole, band 4 in slots 0…4, 5…9, 10…14, 15…19; a
// range's slot is a band-order position, index mod 20, catalog position 20 · band + slot; analyze A1). For every
// stored entry of the range:
// - the plain count (`BloomSolverFixtures.plainCount`, the independent run over every loop, the flag ignored) is 1
//   and the stored target is that loop (its independent run reads "synced:…");
// - the plain breadth-first depth from the start to the target (`BloomSolverFixtures.plainReach(_:from:)`) equals
//   the move count, and the stored edits applied one by one from the start end at the target;
// - `PuzzleValidator.certify` of the stored edits with the `.goal` promise and `FairnessBudget(minLength: 1,
//   maxLength: moves, maxBranching: 32, nodeBudget: FairnessBudget.maxNodes)` is `.valid` with one solved state and
//   shortest = moves.
// The largest explored-state count of the range is printed beside the model's (research D6: 19, 64, 376, 1,909 for
// bands 1 … 4; 3,367, 3,367, 3,367, 4,096 for band 5's ranges), never asserted.
//
// Seconds per case are printed (`PROBE oracle-seconds band <b> slots <x>…<y> proof - oracle <t>`; the proof half is
// printed by `PhaseGardenCurriculumTests`, analyze A10), never asserted; research D6 measured at most 0.74 s serial
// per case. The stored catalog is agent F's `PhaseGardenCurriculumTests.stored` (decoded once per process) and the
// ranges its `proofRanges`; each cross-file name is used in one adapter below so a rename is one line. Explicit
// types, plain loops, no nested literals; a plain `catch` around every throwing call; no random source; the clock
// only for printed seconds.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhaseGardenCore

@Suite struct PhaseGardenOracleTests {
    typealias Level = PhaseGardenLevel
    typealias Entry = PhaseGardenCurriculumEntry
    typealias Puzzle = PhaseGardenPuzzle
    typealias Run = PhaseGardenRun

    /// The largest branching the certification allows: 32 = 8 · 4, the most edits a loop offers (`Run.moves`).
    static let maxBranching: Int = 32
    /// The catalog entries per band.
    static let perBand: Int = 20

    // MARK: Adapters (one line per cross-file name)

    /// The stored catalog's entries (agent F's `stored`, the resource decoded once per process).
    static func storedEntries() throws -> [Entry] {
        try PhaseGardenCurriculumTests.stored.get().entries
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

    /// The model's largest explored-state count of `range` (research D6), printed beside the measured one.
    static func modelExploredMax(_ range: ProofRange) -> String {
        let whole: [Int] = [19, 64, 376, 1_909]
        if range.band >= 0 && range.band < whole.count { return String(whole[range.band]) }
        if range.band == 4 { return range.slots.lowerBound >= 15 ? "4096" : "3367" }
        return "-"
    }

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    /// The loop reached by applying `entry`'s stored edits one by one from its start; nil when an edit is refused.
    static func replayed(_ entry: Entry) -> GustLoop? {
        var state: GustLoop = entry.level.startGusts
        for edit in entry.moves {
            guard let next = Run.applied(entry.level, state, edit) else { return nil }
            state = next
        }
        return state
    }

    /// `PuzzleValidator.certify` of `entry`'s stored edits from its start, with the `.goal` promise and depth =
    /// moves; nil (an issue recorded) when the budget or the puzzle level is refused.
    static func certificate(_ entry: Entry) -> PuzzleCertificate? {
        let rules: Puzzle = Puzzle(level: entry.level)
        do {
            let budget: FairnessBudget = try FairnessBudget(
                minLength: 1, maxLength: entry.moveCount, maxBranching: maxBranching,
                nodeBudget: FairnessBudget.maxNodes)
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                rulesID: rules.rulesID, start: rules.start, solution: entry.moves, uniqueness: .goal,
                budget: budget)
            return PuzzleValidator.certify(level, rules: rules)
        } catch {
            Issue.record("\(entry.level.id): the certification input is refused: \(error)")
            return nil
        }
    }

    // MARK: Plain oracles and certify (FR-R03G2103-006, SC-R03G2103-002)

    @Test(arguments: PhaseGardenCurriculumTests.proofRanges)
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
            let targetLine: String = IndependentGarden.line(entry.target.values)
            #expect(entry.moveCount == entry.moves.count, "\(id): move count")
            let count: Int = BloomSolverFixtures.plainCount(level)
            #expect(count == 1, "\(id): plain count")
            let judgement: String = IndependentGarden.run(level, entry.target.values).judgement
            let syncs: Bool = judgement.hasPrefix("synced:")
            #expect(syncs, "\(id): the stored target \(targetLine) syncs (\(judgement))")
            let reach: [String: Int] = BloomSolverFixtures.plainReach(level, from: level.gusts)
            let depth: Int? = reach[targetLine]
            #expect(depth == entry.moveCount, "\(id): plain depth to \(targetLine)")
            let end: GustLoop? = Self.replayed(entry)
            #expect(end == entry.target, "\(id): the stored edits end at the target")
            guard let certified = Self.certificate(entry) else { continue }
            #expect(certified.verdict == .valid, "\(id): verdict \(certified.verdict)")
            #expect(certified.solvedStates == 1, "\(id): one solved state")
            #expect(certified.shortest == entry.moveCount, "\(id): shortest")
            exploredMax = max(exploredMax, certified.explored)
            let agrees: Bool = count == 1 && syncs && depth == entry.moveCount && end == entry.target
                && certified.verdict == .valid && certified.solvedStates == 1
                && certified.shortest == entry.moveCount
            if agrees { proven += 1 }
        }
        #expect(proven == range.slots.count, "\(range.testDescription): proven entries")
        print("PROBE oracle-explored-max \(exploredMax) model \(Self.modelExploredMax(range)) "
              + "\(range.testDescription)")
        print("PROBE oracle-seconds \(range.testDescription) proof - oracle \(Self.seconds(clock.now - started))")
    }
}
