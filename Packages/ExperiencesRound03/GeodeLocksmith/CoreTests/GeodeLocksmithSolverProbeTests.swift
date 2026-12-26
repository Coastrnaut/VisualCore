// GeodeLocksmithSolverProbeTests — feature R03-G25-02 T-R03G2502-018 (agent D) (User Story 5; FR-R03G2502-010; spec
// §Nonfunctional guardrails; contracts/solver.md §Tests; tasks.md "Probe lines are owned per suite"). A non-failing
// probe: no `#expect` and no `Issue.record`; a thrown error is printed as `PROBE error <text>`. On every run it prints
// exactly once each the eight FR-R03G2502-010 lines
//   PROBE replay-digest <hex>                the replay digest of the 27-action list on r03-g25-locked
//   PROBE replay-digest-action15-v2 <hex>    the same list with action 15 turning g1 by -1
//   PROBE replay-digest-empty <hex>          the empty list (the start fingerprint alone)
//   PROBE fx-small-ms <n>                    one default-budget `solve(fx-small)`, integer milliseconds
//   PROBE deep-ms <n>                        one default-budget `solve(deep)`, integer milliseconds
//   PROBE deep-work <n>                      the work of that same search (model 211)
//   PROBE worst-ms <n>                       one default-budget `solve(worst)`, integer milliseconds
//   PROBE worst-work <n>                     the work of that same search (model 3145)
// The action lists are the shared `GeodeLocksmithReplayScript` of the replay test file, never a second copy; the
// levels are `GeodeLocksmithFixtures.locked()`, `fxSmall()` and `deep()` and
// `GeodeLocksmithSolverFixtures.worst()`.
// The suite runs inside every run of the target `GeodeLocksmithCoreTests`, so a host-core log also holds these
// lines; it is the only suite of the target that prints a line starting `PROBE ` (the replay suite's pin helper prints
// its labelled digest lines). `ContinuousClock` here is the only clock of the feature; the times are printed, never
// asserted.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GeodeLocksmithCore

@Suite struct GeodeLocksmithSolverProbeTests {
    /// Integer milliseconds of `duration` (seconds · 1,000 plus attoseconds / 10¹⁵, truncated toward zero). Exact for
    /// any duration below about 292 million years; cost O(1).
    static func milliseconds(_ duration: Duration) -> Int64 {
        let parts: (seconds: Int64, attoseconds: Int64) = duration.components
        return parts.seconds * 1_000 + parts.attoseconds / 1_000_000_000_000_000
    }

    /// The work of `result` (search nodes): the witness's for `solved` and `trivial`, else the payload's for
    /// `unsolvable` and `undecided`. Exact; cost O(1).
    static func work(_ result: GeodeLocksmithSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): witness.work
        case .unsolvable(let work, _): work
        case .undecided(let work): work
        }
    }

    /// Prints the three replay digests of r03-g25-locked (FR-R03G2502-010). Never fails; a level that does not build
    /// prints `PROBE error <text>`. Deterministic; cost three replays of at most 27 actions.
    @Test func replayDigests() {
        let level: GeodeLocksmithLevel
        do {
            level = try GeodeLocksmithFixtures.locked()
        } catch {
            print("PROBE error locked: \(error)")
            return
        }
        let digest: String = GeodeLocksmithReplay.digest(level, actions: GeodeLocksmithReplayScript.actions)
        print("PROBE replay-digest \(digest)")
        let changed: String = GeodeLocksmithReplay.digest(level,
                                                            actions: GeodeLocksmithReplayScript.actionFifteenV2())
        print("PROBE replay-digest-action15-v2 \(changed)")
        let empty: String = GeodeLocksmithReplay.digest(level, actions: [])
        print("PROBE replay-digest-empty \(empty)")
    }

    /// Times one default-budget `solve(fx-small)` and prints the milliseconds. Never fails; a refusal prints
    /// `PROBE error <text>`. Cost one search of 145 nodes (model).
    @Test func fxSmallAtTheDefaultBudget() {
        let level: GeodeLocksmithLevel
        do {
            level = try GeodeLocksmithFixtures.fxSmall()
        } catch {
            print("PROBE error fx-small: \(error)")
            return
        }
        let start: ContinuousClock.Instant = ContinuousClock.now
        do {
            _ = try GeodeLocksmithSolver.solve(level)
        } catch {
            print("PROBE error fx-small solve: \(error)")
            return
        }
        let elapsed: Duration = ContinuousClock.now - start
        print("PROBE fx-small-ms \(Self.milliseconds(elapsed))")
    }

    /// Times one default-budget `solve(deep)` and prints the milliseconds and the work of that search. Never fails;
    /// a refusal prints `PROBE error <text>`. Cost one search of 211 nodes (model).
    @Test func deepAtTheDefaultBudget() {
        let level: GeodeLocksmithLevel
        do {
            level = try GeodeLocksmithFixtures.deep()
        } catch {
            print("PROBE error deep: \(error)")
            return
        }
        let start: ContinuousClock.Instant = ContinuousClock.now
        let timed: GeodeLocksmithSolverResult
        do {
            timed = try GeodeLocksmithSolver.solve(level)
        } catch {
            print("PROBE error deep solve: \(error)")
            return
        }
        let elapsed: Duration = ContinuousClock.now - start
        print("PROBE deep-ms \(Self.milliseconds(elapsed))")
        print("PROBE deep-work \(Self.work(timed))")
    }

    /// Times one default-budget `solve(worst)` and prints the milliseconds and the work of that search. Never fails;
    /// a refusal prints `PROBE error <text>`. Cost one search of 3,145 nodes (model; below the node bound 10,885).
    @Test func worstAtTheDefaultBudget() {
        let level: GeodeLocksmithLevel
        do {
            level = try GeodeLocksmithSolverFixtures.worst()
        } catch {
            print("PROBE error worst: \(error)")
            return
        }
        let start: ContinuousClock.Instant = ContinuousClock.now
        let timed: GeodeLocksmithSolverResult
        do {
            timed = try GeodeLocksmithSolver.solve(level)
        } catch {
            print("PROBE error worst solve: \(error)")
            return
        }
        let elapsed: Duration = ContinuousClock.now - start
        print("PROBE worst-ms \(Self.milliseconds(elapsed))")
        print("PROBE worst-work \(Self.work(timed))")
    }
}
