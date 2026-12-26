// AuroraGeodeSolverProbeTests — feature R03-G23-02 T-R03G2302-017 (agent D) (User Story 5; FR-R03G2302-010; spec
// §Nonfunctional guardrails; research S9; contracts/solver.md §`AuroraGeodeSolverProbeTests`; analyze A3, A9). A
// non-failing probe: no `#expect` and no `Issue.record`; a thrown error is printed as `PROBE error <text>`. On every
// run it prints exactly once each the six FR-R03G2302-010 lines it owns:
//   PROBE replay-digest <hex>                the replay digest of the 24-action list on r03-g23-locked
//   PROBE replay-digest-action7-a3 <hex>     the same list with action 7 turning s1 to aim 3
//   PROBE replay-digest-empty <hex>          the empty list (the start fingerprint alone)
//   PROBE fx-small-ms <n>                    one default-budget `solve(fx-small)`, whole milliseconds
//   PROBE wide-ms <n>                        one `solve(wide, budget: 10_000)`, whole milliseconds
//   PROBE wide-work <n>                      the work of that same search (model 10000, `undecided(work: 10000)`)
// The other two lines of FR-R03G2302-010, `PROBE worst-ms` and `PROBE worst-work`, come from the worst suite
// (`AuroraGeodeSolverWorstTests`), which times its one search at 10,000 through ``milliseconds(_:)`` here; this suite
// runs no worst search. The action lists are the shared `AuroraGeodeReplayScript` of the replay test file, never a
// second copy; the levels are `AuroraGeodeFixtures.locked()`, `fxSmall()` and `wide()`.
// The suite runs inside every run of the target `AuroraGeodeCoreTests` (so a host-core log also holds these lines, and
// `PROBE replay-digest` a second time, from `AuroraGeodeReplayTests.replayDigestIsPinned`); the `probe` row filters it
// together with the worst suite, so the probe log holds each of the eight lines once (plan §Context lifecycle).
// `ContinuousClock` is the only clock of the feature; the times are printed, never asserted.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import AuroraGeodeCore

@Suite struct AuroraGeodeSolverProbeTests {
    /// Whole milliseconds of `duration` (seconds · 1,000 plus attoseconds / 10¹⁵, truncated toward zero), the one
    /// conversion of the printed times of this suite and of `AuroraGeodeSolverWorstTests`. Exact for any duration
    /// below about 292 million years; cost O(1).
    static func milliseconds(_ duration: Duration) -> Int64 {
        let parts: (seconds: Int64, attoseconds: Int64) = duration.components
        return parts.seconds * 1_000 + parts.attoseconds / 1_000_000_000_000_000
    }

    /// The work of `result`: the witness's for `solved` and `trivial`, else the payload's. Exact; cost O(1).
    static func work(_ result: AuroraGeodeSolverResult) -> Int {
        switch result {
        case .solved(let found), .trivial(let found): found.work
        case .stranded(_, _, let visited, _): visited
        case .unsolvable(let visited, _): visited
        case .undecided(let visited): visited
        }
    }

    /// Prints the three replay digests of r03-g23-locked (FR-R03G2302-010). Never fails; a level that does not build
    /// prints `PROBE error <text>`. Deterministic; cost three replays of at most 24 actions.
    @Test func printsReplayDigests() throws {
        let level: AuroraGeodeLevel
        do {
            level = try AuroraGeodeFixtures.locked()
        } catch {
            print("PROBE error locked: \(error)")
            return
        }
        let digest: String = AuroraGeodeReplay.digest(level, actions: AuroraGeodeReplayScript.actions())
        print("PROBE replay-digest \(digest)")
        let changed: String = AuroraGeodeReplay.digest(level, actions: AuroraGeodeReplayScript.actionSevenAimThree())
        print("PROBE replay-digest-action7-a3 \(changed)")
        let empty: String = AuroraGeodeReplay.digest(level, actions: [])
        print("PROBE replay-digest-empty \(empty)")
    }

    /// Times one default-budget `solve(fx-small)` and prints the whole milliseconds. Never fails; a refusal prints
    /// `PROBE error <text>`. Cost one solve of work 2,366 (model: 793 enumeration nodes and 1,573 walk states).
    @Test func printsSmallFixtureTime() throws {
        let level: AuroraGeodeLevel
        do {
            level = try AuroraGeodeFixtures.fxSmall()
        } catch {
            print("PROBE error fx-small: \(error)")
            return
        }
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        do {
            _ = try AuroraGeodeSolver.solve(level)
        } catch {
            print("PROBE error fx-small solve: \(error)")
            return
        }
        let elapsed: Duration = clock.now - start
        print("PROBE fx-small-ms \(Self.milliseconds(elapsed))")
    }

    /// Times one `solve(wide, budget: 10_000)` and prints the whole milliseconds and the work of that search (model
    /// `undecided(work: 10000)`; r03-g23-wide needs 397,550,497 enumeration nodes, above `maxBudget`). Never fails; a
    /// refusal prints `PROBE error <text>`. Cost one search stopped at 10,000 nodes.
    @Test func printsWideTimeAndWork() throws {
        let level: AuroraGeodeLevel
        do {
            level = try AuroraGeodeFixtures.wide()
        } catch {
            print("PROBE error wide: \(error)")
            return
        }
        let clock: ContinuousClock = ContinuousClock()
        let start: ContinuousClock.Instant = clock.now
        let timed: AuroraGeodeSolverResult
        do {
            timed = try AuroraGeodeSolver.solve(level, budget: 10_000)
        } catch {
            print("PROBE error wide solve: \(error)")
            return
        }
        let elapsed: Duration = clock.now - start
        print("PROBE wide-ms \(Self.milliseconds(elapsed))")
        print("PROBE wide-work \(Self.work(timed))")
    }
}
