// MoireObservatorySolverProbeTests — feature R03-G22-02 T-R03G2202-014 (agent D) (User Story 5; FR-R03G2202-010; spec
// §Nonfunctional guardrails; research S8, S12 and §Tuning; tasks.md "The probe prints what it promises"). A
// non-failing probe: no `#expect` and no `Issue.record`; a thrown error is printed as `PROBE error <text>`. On every
// run it prints exactly once each the eight FR-R03G2202-010 lines
//   PROBE replay-digest <hex>                the replay digest of the 22-action list on r03-g22-fx-small
//   PROBE replay-digest-action7-r4 <hex>     the same list with action 7 setting l1 to rotation 4
//   PROBE replay-digest-empty <hex>          the empty list (the start fingerprint alone)
//   PROBE fx-small-ms <n>                    one default-budget `solve(fx-small)`, integer milliseconds
//   PROBE wide-ms <n>                        one default-budget `solve(wide)`, integer milliseconds
//   PROBE wide-work <n>                      the work of that same search (model 1,345)
//   PROBE worst-ms <n>                       one default-budget `solve(worst)`, integer milliseconds
//   PROBE worst-work <n>                     the work of that same search (model 32,761, the node bound)
// The action lists are the shared `MoireReplayScript` of the replay test file, never a second copy; the levels are
// `MoireObservatoryFixtures.fxSmall()` and `wide()` and `MoireSolverFixtures.worst()`. The suite runs inside every run
// of the target `MoireObservatoryCoreTests` (so a host-core log also holds these lines, and `PROBE replay-digest`
// twice, once from `MoireObservatoryReplayTests.replayDigestIsPinned`): each run searches r03-g22-worst three times,
// twice in `MoireObservatorySolverTests.worstLevelAttainsTheNodeBound` and once here, the probe's search in parallel
// with the test's (plan §Context lifecycle). `ContinuousClock` here is the only clock of the feature; the times are
// printed, never asserted (tasks.md §The worst level and the clarify fallback reads `PROBE worst-ms`).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import MoireObservatoryCore

@Suite struct MoireObservatorySolverProbeTests {
    /// Integer milliseconds of `duration` (seconds · 1,000 plus attoseconds / 10¹⁵, truncated toward zero). Exact for
    /// any duration below about 292 million years; cost O(1).
    static func milliseconds(_ duration: Duration) -> Int64 {
        let parts: (seconds: Int64, attoseconds: Int64) = duration.components
        return parts.seconds * 1_000 + parts.attoseconds / 1_000_000_000_000_000
    }

    /// The work of `result` (search nodes): the witness's for `solved` and `trivial`, else the payload's for
    /// `unsolvable` and `undecided`. Exact; cost O(1).
    static func work(_ result: MoireSolverResult) -> Int {
        switch result {
        case .solved(let found), .trivial(let found): found.work
        case .unsolvable(let visited, _): visited
        case .undecided(let visited): visited
        }
    }

    /// Prints the three replay digests of r03-g22-fx-small (FR-R03G2202-010). Never fails; a level that does not
    /// build prints `PROBE error <text>`. Deterministic; cost three replays of at most 22 actions.
    @Test func replayDigests() {
        let level: MoireObservatoryLevel
        do {
            level = try MoireObservatoryFixtures.fxSmall()
        } catch {
            print("PROBE error fx-small: \(error)")
            return
        }
        let digest: String = MoireObservatoryReplay.digest(level, actions: MoireReplayScript.actions)
        print("PROBE replay-digest \(digest)")
        let changed: String = MoireObservatoryReplay.digest(level, actions: MoireReplayScript.actionSevenR4())
        print("PROBE replay-digest-action7-r4 \(changed)")
        let empty: String = MoireObservatoryReplay.digest(level, actions: [])
        print("PROBE replay-digest-empty \(empty)")
    }

    /// Times one default-budget `solve(fx-small)` and prints the milliseconds. Never fails; a refusal prints
    /// `PROBE error <text>`. Cost one search of 353 nodes (model).
    @Test func fxSmallAtTheDefaultBudget() {
        let level: MoireObservatoryLevel
        do {
            level = try MoireObservatoryFixtures.fxSmall()
        } catch {
            print("PROBE error fx-small: \(error)")
            return
        }
        let start: ContinuousClock.Instant = ContinuousClock.now
        do {
            _ = try MoireObservatorySolver.solve(level)
        } catch {
            print("PROBE error fx-small solve: \(error)")
            return
        }
        let elapsed: Duration = ContinuousClock.now - start
        print("PROBE fx-small-ms \(Self.milliseconds(elapsed))")
    }

    /// Times one default-budget `solve(wide)` and prints the milliseconds and the work of that search. Never fails;
    /// a refusal prints `PROBE error <text>`. Cost one search of 1,345 nodes (model).
    @Test func wideAtTheDefaultBudget() {
        let level: MoireObservatoryLevel
        do {
            level = try MoireObservatoryFixtures.wide()
        } catch {
            print("PROBE error wide: \(error)")
            return
        }
        let start: ContinuousClock.Instant = ContinuousClock.now
        let timed: MoireSolverResult
        do {
            timed = try MoireObservatorySolver.solve(level)
        } catch {
            print("PROBE error wide solve: \(error)")
            return
        }
        let elapsed: Duration = ContinuousClock.now - start
        print("PROBE wide-ms \(Self.milliseconds(elapsed))")
        print("PROBE wide-work \(Self.work(timed))")
    }

    /// Times one default-budget `solve(worst)` and prints the milliseconds and the work of that search. Never fails;
    /// a refusal prints `PROBE error <text>`. Cost one search of 32,761 nodes (model; the node bound at the level
    /// limits), about 1.2 s unloaded at tasks time (research S12).
    @Test func worstAtTheDefaultBudget() {
        let level: MoireObservatoryLevel
        do {
            level = try MoireSolverFixtures.worst()
        } catch {
            print("PROBE error worst: \(error)")
            return
        }
        let start: ContinuousClock.Instant = ContinuousClock.now
        let timed: MoireSolverResult
        do {
            timed = try MoireObservatorySolver.solve(level)
        } catch {
            print("PROBE error worst solve: \(error)")
            return
        }
        let elapsed: Duration = ContinuousClock.now - start
        print("PROBE worst-ms \(Self.milliseconds(elapsed))")
        print("PROBE worst-work \(Self.work(timed))")
    }
}
