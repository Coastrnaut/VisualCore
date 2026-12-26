// PhaseGardenSolverProbeTests — feature R03-G21-02 T-R03G2102-015 (agent D) (User Story 5; FR-R03G2102-010; spec
// §Nonfunctional guardrails; research S9, S12 and §Tuning; tasks.md "The probe prints what it promises"). A
// non-failing probe: no `#expect` and no `Issue.record`; a thrown error is printed as `PROBE error <text>`. On every
// run it prints exactly once each the six FR-R03G2102-010 lines
//   PROBE replay-digest <hex>                the replay digest of the 22-action list on r03-g21-fx-small
//   PROBE replay-digest-action5-f2 <hex>     the same list with action 5 setting s1 to f2
//   PROBE replay-digest-empty <hex>          the empty list (the start fingerprint alone)
//   PROBE fx-small-ms <n>                    one default-budget `solve(fx-small)`, integer milliseconds
//   PROBE wide-20k-ms <n>                    one `solve(wide, budget: 20,000)`, integer milliseconds
//   PROBE wide-20k-work <n>                  the work of that same search (model 20,000)
// The action lists are the shared `BloomReplayScript` of the replay test file, never a second copy. `r03-g21-wide` is
// searched only at budget 20,000, never at the default budget (clarify C4), and once here. `ContinuousClock` here is
// the only clock of the feature; the times are printed, never asserted.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhaseGardenCore

@Suite struct PhaseGardenSolverProbeTests {
    /// The budget of the one timed wide search (clarify C4): 20,000 search nodes.
    static let wideBudget: Int = 20_000

    /// Integer milliseconds of `duration` (seconds · 1,000 plus attoseconds / 10¹⁵, truncated). Exact; cost O(1).
    static func milliseconds(_ duration: Duration) -> Int64 {
        let parts: (seconds: Int64, attoseconds: Int64) = duration.components
        return parts.seconds * 1_000 + parts.attoseconds / 1_000_000_000_000_000
    }

    /// The work of `result`: the witness's for solved or trivial, else the payload's. Exact; cost O(1).
    static func work(_ result: BloomSolverResult) -> Int {
        switch result {
        case .solved(let found), .trivial(let found): found.work
        case .unsolvable(let visited, _): visited
        case .undecided(let visited): visited
        }
    }

    /// Prints the three replay digests of r03-g21-fx-small (FR-R03G2102-010). Never fails; a level that does not
    /// build prints `PROBE error <text>`. Deterministic; cost three replays of at most 22 actions.
    @Test func replayDigests() {
        let level: PhaseGardenLevel
        do {
            level = try PhaseGardenFixtures.fxSmall()
        } catch {
            print("PROBE error fx-small: \(error)")
            return
        }
        let digest: String = PhaseGardenReplay.digest(level, actions: BloomReplayScript.actions)
        print("PROBE replay-digest \(digest)")
        let changed: String = PhaseGardenReplay.digest(level, actions: BloomReplayScript.actionFiveF2())
        print("PROBE replay-digest-action5-f2 \(changed)")
        let empty: String = PhaseGardenReplay.digest(level, actions: [])
        print("PROBE replay-digest-empty \(empty)")
    }

    /// Times one default-budget `solve(fx-small)` and prints the milliseconds. Never fails; a refusal prints
    /// `PROBE error <text>`. Cost one search of 5,033 nodes (model).
    @Test func fxSmallAtTheDefaultBudget() {
        let level: PhaseGardenLevel
        do {
            level = try PhaseGardenFixtures.fxSmall()
        } catch {
            print("PROBE error fx-small: \(error)")
            return
        }
        let start: ContinuousClock.Instant = ContinuousClock.now
        do {
            _ = try PhaseGardenSolver.solve(level)
        } catch {
            print("PROBE error fx-small solve: \(error)")
            return
        }
        let elapsed: Duration = ContinuousClock.now - start
        print("PROBE fx-small-ms \(Self.milliseconds(elapsed))")
    }

    /// Times one `solve(wide, budget: 20,000)` and prints the milliseconds and the work of that search. Never fails;
    /// a refusal prints `PROBE error <text>`. Cost one search of at most 20,000 nodes.
    @Test func wideAtTwentyThousand() {
        let level: PhaseGardenLevel
        do {
            level = try PhaseGardenFixtures.wide()
        } catch {
            print("PROBE error wide: \(error)")
            return
        }
        let start: ContinuousClock.Instant = ContinuousClock.now
        let timed: BloomSolverResult
        do {
            timed = try PhaseGardenSolver.solve(level, budget: Self.wideBudget)
        } catch {
            print("PROBE error wide-20k: \(error)")
            return
        }
        let elapsed: Duration = ContinuousClock.now - start
        print("PROBE wide-20k-ms \(Self.milliseconds(elapsed))")
        print("PROBE wide-20k-work \(Self.work(timed))")
    }
}
