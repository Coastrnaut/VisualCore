// AuroraGeodeSolverWorstTests — feature R03-G23-02 T-R03G2302-009 (agent C) (User Story 2; FR-R03G2302-005, 010;
// SC-R03G2302-003, 004; clarify Q3 fallback, amendment P1; contracts/solver.md §AuroraGeodeSolverWorstTests).
// `r03-g23-worst` (crystal 10 × 10 without cuts, 81 interior points, two free sources, every side targeted with all
// three bands, budget 40; `AuroraGeodeSolverFixtures.worst()`) attains the enumeration half of the two-free-source
// bound. This suite searches it exactly once per run of the target, at the fallback budget 10,000 (`undecided`), and
// prints the time and the work as `PROBE worst-ms <n>` (through `AuroraGeodeSolverProbeTests.milliseconds(_:)`,
// printed, never asserted) and `PROBE worst-work <n>`. The 425,745 nodes of the model's worst row are arithmetic, not
// a search: the second test computes them, the 414,720 boards, the 419,904 certificate entries (above the 65,536
// kept, so the certificate would be nil) and the bound 840,465 below `defaultBudget` from the level, and compares the
// worst row of `AuroraGeodeSolverFixtures.rowLines` with them. Deterministic: no random source; the clock only feeds
// the printed time.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import AuroraGeodeCore

@Suite struct AuroraGeodeSolverWorstTests {
    /// One search of worst at the fallback budget 10,000: `undecided(work: 10000)`; time and work printed.
    @Test func worstLevelIsUndecidedAtTheFallbackBudget() throws {
        let level: AuroraGeodeLevel = try AuroraGeodeSolverFixtures.worst()
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        let result: AuroraGeodeSolverResult = try AuroraGeodeSolver.solve(level, budget: 10_000)
        let elapsed: Duration = clock.now - start
        print("PROBE worst-ms \(AuroraGeodeSolverProbeTests.milliseconds(elapsed))")
        #expect(result == .undecided(work: 10_000))
        if case let .undecided(work) = result {
            print("PROBE worst-work \(work)")
        } else {
            Issue.record("worst at 10,000 was decided")
        }
    }

    /// No search: the fingerprint, 81 interior points, domain sizes [8, 81, 8, 81], 414,720 boards, 425,745 nodes,
    /// 419,904 entries > 65,536 and 840,465 < `defaultBudget`, each computed here, equal to the model's worst row.
    @Test func worstLevelBoundsFollowByArithmetic() throws {
        let level: AuroraGeodeLevel = try AuroraGeodeSolverFixtures.worst()
        #expect(level.fingerprint == "3f91b0995bcec19be557adb6730486305133064715f1ae52ca677db96ca5b6e7")
        #expect(level.freeSources == [0, 1])
        let interior: Int = AuroraGeodeCrystal.interior(level).count
        #expect(interior == 81)
        #expect(AuroraGeodeReference.interior(level).count == 81)
        let sizes: [Int] = AuroraGeodeCrystal.domainSizes(level)
        #expect(sizes == [8, 81, 8, 81])
        var boards: Int = 1
        var free: Int = interior
        for _ in level.freeSources {
            boards *= AuroraGeodeLevel.compassCount * free
            free -= 1
        }
        #expect(boards == 648 * 640)
        #expect(boards == 414_720)
        var nodes: Int = 1
        var live: Int = 1
        var layers: [Int] = [1]
        for size in sizes {
            live *= size
            nodes += live
            layers.append(live)
        }
        #expect(layers == [1, 8, 648, 5_184, 419_904])
        #expect(nodes == 425_745)
        let entries: Int = live
        #expect(entries == 419_904)
        #expect(entries > AuroraGeodeSolver.certificateLimit)
        #expect(nodes + boards == 840_465)
        #expect(nodes + boards < AuroraGeodeSolver.defaultBudget)
        let row: AuroraGeodeModelRow = try #require(AuroraGeodeSolverFixtures.row("r03-g23-worst"))
        #expect(row.verdict == "unsolvable")
        #expect(row.solutions == 0)
        #expect(row.searchWork == nodes)
        #expect(row.states == 0)
        #expect(row.entries == nil)
        #expect(row.edits == nil)
        #expect(row.target == nil)
        #expect(row.witness.isEmpty)
        #expect(row.contrast == nil)
    }
}
