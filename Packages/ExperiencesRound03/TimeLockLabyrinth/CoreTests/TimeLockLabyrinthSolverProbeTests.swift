// TimeLockLabyrinthSolverProbeTests — feature R03-G20-02 T-R03G2002-016 (agent D) (User Story 5; FR-R03G2002-010;
// spec §Nonfunctional guardrails; research S9 and §Tuning; tasks.md "The probe prints what it promises"). A
// non-failing probe: no `#expect` and no `Issue.record`; a thrown error is printed as `PROBE error <text>`. On every
// run it prints exactly once each the three FR-R03G2002-010 lines
//   PROBE replay-digest <hex>                 the replay digest of the 21-action list on r03-g20-fx-small
//   PROBE replay-digest-action5-slot2 <hex>   the same list with action 5 holding g0 in slot 2
//   PROBE wide-100k-ms <n>                    one `solve(wide, budget: 100,000)`, integer milliseconds
// and, beside the time, `PROBE wide-100k-work <n>` and `PROBE wide-100k-runs <n>` (the visited nodes and the timeline
// runs of the same search, for research §Tuning; model 100,000 and 50,183). The action list is the shared
// `LabyrinthReplayScript.actions` of the replay test file, never a second copy. `r03-g20-wide` is searched only at
// budget 100,000, never at the default budget (clarify C4). `ContinuousClock` here is the only clock of the feature;
// the time is printed, never asserted.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import TimeLockLabyrinthCore

@Suite struct LabyrinthSolverProbeTests {
    /// The budget of the one timed wide search (clarify C4): 100,000 visited nodes.
    static let wideBudget: Int = 100_000

    /// Integer milliseconds of `duration` (seconds · 1,000 plus attoseconds / 10¹⁵, truncated). Exact; cost O(1).
    static func milliseconds(_ duration: Duration) -> Int64 {
        let parts: (seconds: Int64, attoseconds: Int64) = duration.components
        return parts.seconds * 1_000 + parts.attoseconds / 1_000_000_000_000_000
    }

    /// Prints the two replay digests of r03-g20-fx-small (FR-R03G2002-010). Never fails; a level that does not
    /// build prints `PROBE error <text>`. Deterministic; cost two replays of 21 actions.
    @Test func replayDigests() {
        let level: TimeLockLabyrinthLevel
        do {
            level = try LabyrinthFixtures.fxSmall()
        } catch {
            print("PROBE error fx-small: \(error)")
            return
        }
        let digest: String = TimeLockLabyrinthReplay.digest(level, actions: LabyrinthReplayScript.actions)
        print("PROBE replay-digest \(digest)")
        let changed: String = TimeLockLabyrinthReplay.digest(level, actions: LabyrinthReplayScript.actionFiveSlotTwo())
        print("PROBE replay-digest-action5-slot2 \(changed)")
    }

    /// Times one `solve(wide, budget: 100,000)` and prints the milliseconds, the work and the timeline runs. Never
    /// fails; a refusal prints `PROBE error <text>`. The timed call is `solve`; the work and runs come from one
    /// untimed `searched` call with the same inputs (deterministic, so equal to the timed search's). Cost two
    /// searches of at most 100,000 nodes each.
    @Test func wideAtOneHundredThousand() {
        let level: TimeLockLabyrinthLevel
        do {
            level = try LabyrinthFixtures.wide()
        } catch {
            print("PROBE error wide: \(error)")
            return
        }
        let start: ContinuousClock.Instant = ContinuousClock.now
        let timed: LabyrinthSolverResult
        do {
            timed = try TimeLockLabyrinthSolver.solve(level, budget: Self.wideBudget)
        } catch {
            print("PROBE error wide-100k: \(error)")
            return
        }
        let elapsed: Duration = ContinuousClock.now - start
        print("PROBE wide-100k-ms \(Self.milliseconds(elapsed))")
        let observed: (result: LabyrinthSolverResult, timelineRuns: Int)
        do {
            observed = try TimeLockLabyrinthSolver.searched(level, start: nil, budget: Self.wideBudget)
        } catch {
            print("PROBE error wide-100k searched: \(error)")
            return
        }
        let work: Int
        switch timed {
        case .undecided(let visited): work = visited
        case .unsolvable(let visited, _): work = visited
        case .solved(let found), .trivial(let found): work = found.work
        }
        print("PROBE wide-100k-work \(work)")
        print("PROBE wide-100k-runs \(observed.timelineRuns)")
        if observed.result != timed {
            print("PROBE error wide-100k: the searched result differs from the timed one")
        }
    }
}
