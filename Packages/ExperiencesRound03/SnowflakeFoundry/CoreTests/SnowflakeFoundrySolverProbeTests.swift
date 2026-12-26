// SnowflakeFoundrySolverProbeTests — feature R03-G24-02 T-R03G2402-018 (agent D) (User Story 5; FR-R03G2402-010; spec
// §Nonfunctional guardrails; contracts/solver.md §Tests; tasks.md "Probe lines are owned per suite"). A non-failing
// probe: no `#expect` and no `Issue.record`; a thrown error is printed as `PROBE error <text>`. On every run it prints
// exactly once each the eight FR-R03G2402-010 lines
//   PROBE replay-digest <hex>                the replay digest of the 22-action list on r03-g24-locked
//   PROBE replay-digest-action7-v2 <hex>     the same list with action 7 setting k3 to 2
//   PROBE replay-digest-empty <hex>          the empty list (the start fingerprint alone)
//   PROBE fx-small-ms <n>                    one default-budget `solve(fx-small)`, integer milliseconds
//   PROBE wide-ms <n>                        one default-budget `solve(wide)`, integer milliseconds
//   PROBE wide-work <n>                      the work of that same search (model 79)
//   PROBE worst-ms <n>                       one default-budget `solve(worst)`, integer milliseconds
//   PROBE worst-work <n>                     the work of that same search (model 898)
// The action lists are the shared `SnowflakeFoundryReplayScript` of the replay test file, never a second copy; the
// levels are `SnowflakeFoundryFixtures.locked()`, `fxSmall()` and `wide()` and
// `SnowflakeFoundrySolverFixtures.worst()`.
// The suite runs inside every run of the target `SnowflakeFoundryCoreTests`, so a host-core log also holds these
// lines; it is the only suite of the target that prints a line starting `PROBE ` (the replay suite's pin helper prints
// `RECORD …` lines). `ContinuousClock` here is the only clock of the feature; the times are printed, never asserted.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SnowflakeFoundryCore

@Suite struct SnowflakeFoundrySolverProbeTests {
    /// Integer milliseconds of `duration` (seconds · 1,000 plus attoseconds / 10¹⁵, truncated toward zero). Exact for
    /// any duration below about 292 million years; cost O(1).
    static func milliseconds(_ duration: Duration) -> Int64 {
        let parts: (seconds: Int64, attoseconds: Int64) = duration.components
        return parts.seconds * 1_000 + parts.attoseconds / 1_000_000_000_000_000
    }

    /// The work of `result` (search nodes): the witness's for `solved` and `trivial`, else the payload's for
    /// `unsolvable` and `undecided`. Exact; cost O(1).
    static func work(_ result: SnowflakeFoundrySolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): witness.work
        case .unsolvable(let work, _): work
        case .undecided(let work): work
        }
    }

    /// Prints the three replay digests of r03-g24-locked (FR-R03G2402-010). Never fails; a level that does not build
    /// prints `PROBE error <text>`. Deterministic; cost three replays of at most 22 actions.
    @Test func replayDigests() {
        let level: SnowflakeFoundryLevel
        do {
            level = try SnowflakeFoundryFixtures.locked()
        } catch {
            print("PROBE error locked: \(error)")
            return
        }
        let digest: String = SnowflakeFoundryReplay.digest(level, actions: SnowflakeFoundryReplayScript.actions)
        print("PROBE replay-digest \(digest)")
        let changed: String = SnowflakeFoundryReplay.digest(level,
                                                            actions: SnowflakeFoundryReplayScript.actionSevenV2())
        print("PROBE replay-digest-action7-v2 \(changed)")
        let empty: String = SnowflakeFoundryReplay.digest(level, actions: [])
        print("PROBE replay-digest-empty \(empty)")
    }

    /// Times one default-budget `solve(fx-small)` and prints the milliseconds. Never fails; a refusal prints
    /// `PROBE error <text>`. Cost one search of 25 nodes (model).
    @Test func fxSmallAtTheDefaultBudget() {
        let level: SnowflakeFoundryLevel
        do {
            level = try SnowflakeFoundryFixtures.fxSmall()
        } catch {
            print("PROBE error fx-small: \(error)")
            return
        }
        let start: ContinuousClock.Instant = ContinuousClock.now
        do {
            _ = try SnowflakeFoundrySolver.solve(level)
        } catch {
            print("PROBE error fx-small solve: \(error)")
            return
        }
        let elapsed: Duration = ContinuousClock.now - start
        print("PROBE fx-small-ms \(Self.milliseconds(elapsed))")
    }

    /// Times one default-budget `solve(wide)` and prints the milliseconds and the work of that search. Never fails;
    /// a refusal prints `PROBE error <text>`. Cost one search of 79 nodes (model).
    @Test func wideAtTheDefaultBudget() {
        let level: SnowflakeFoundryLevel
        do {
            level = try SnowflakeFoundryFixtures.wide()
        } catch {
            print("PROBE error wide: \(error)")
            return
        }
        let start: ContinuousClock.Instant = ContinuousClock.now
        let timed: SnowflakeFoundrySolverResult
        do {
            timed = try SnowflakeFoundrySolver.solve(level)
        } catch {
            print("PROBE error wide solve: \(error)")
            return
        }
        let elapsed: Duration = ContinuousClock.now - start
        print("PROBE wide-ms \(Self.milliseconds(elapsed))")
        print("PROBE wide-work \(Self.work(timed))")
    }

    /// Times one default-budget `solve(worst)` and prints the milliseconds and the work of that search. Never fails;
    /// a refusal prints `PROBE error <text>`. Cost one search of 898 nodes (model; below the node bound 1,093).
    @Test func worstAtTheDefaultBudget() {
        let level: SnowflakeFoundryLevel
        do {
            level = try SnowflakeFoundrySolverFixtures.worst()
        } catch {
            print("PROBE error worst: \(error)")
            return
        }
        let start: ContinuousClock.Instant = ContinuousClock.now
        let timed: SnowflakeFoundrySolverResult
        do {
            timed = try SnowflakeFoundrySolver.solve(level)
        } catch {
            print("PROBE error worst solve: \(error)")
            return
        }
        let elapsed: Duration = ContinuousClock.now - start
        print("PROBE worst-ms \(Self.milliseconds(elapsed))")
        print("PROBE worst-work \(Self.work(timed))")
    }
}
