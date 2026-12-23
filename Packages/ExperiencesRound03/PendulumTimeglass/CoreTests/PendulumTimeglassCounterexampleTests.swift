// PendulumTimeglassCounterexampleTests — feature R03-G19-01 T-R03G1901-015 (agent D) (User Stories 3 and 5;
// SC-R03G1901-007; spec §Clarifications, §Counterexamples 1–3; contracts/pendulum-timeglass-core.md).
// The certified fixture and the three counterexamples, each checked twice: by the kernel (`PendulumTimeglassRun`,
// `PendulumTimeglassPlay`, `ProductSearch`, `RefutationChecker`) and by the plain evaluation of the shared fixtures
// (`TimeglassFixtures.plainPositions`, `plainJudge`, `plainToggles`, `plainReachable`, `plainDepths`,
// `plainFirstViolation`: its own offset stepping, `t % loop` and pairwise scan), over every reachable schedule and
// every full assignment of the constraint form. The rejected rule variants (shared positions only, contacts over the
// whole horizon, holds on the loop's first pass only) are written here, from plain positions, never from the kernel.
//
// `r03-g19-fx-small`: the start is `contact(6, 0, 1)` with 12 moves; 4,096 reachable schedules; exactly one synced
// (`-|-|2|1,2`, `synced(11)`); 3,775 contacts and 320 unsynced. Fewest edits 3 with 6 shortest sequences, farthest
// 12, 2,510 within the budget of 6. `ProductSearch`: 1,351 units, 87 dead ends on constraint 0 and 588 on 1, the one
// solution [0,0,0,0, 0,0,0,1, 0,0,1,1]. The whole-horizon judgement synchronizes none (bobs 0 and 1 swap between
// ticks 13 and 14); the shared-positions-only judgement still synchronizes exactly the one.
// Counterexample 1 `r03-g19-cx-swap`: 16 schedules, none synced (13 contacts, 3 unsynced); the start swaps bobs 0 and
// 1 between ticks 2 (1, 2) and 3 (2, 1): `contact(3, 0, 1)`; 19 units, 0 solutions (4 dead ends on 0, 6 on 1), the
// refutation checks; a commit reports `impossible`; shared positions only would synchronize 2 (`-|0,1` at 5,
// `0,1|-` at 6).
// Counterexample 2 `r03-g19-cx-repeat`: 4 schedules, none synced, all unsynced; the start's bob stands at 0 at tick
// 5; 7 units, 0 solutions (4 dead ends on 0); holds on the first pass only would synchronize 2 (`0|-`, `-|0`).
// Counterexample 3 `r03-g19-cx-after`: the start is `unsynced`; one of 16 schedules synced (`1|0`, `synced(3)`), 2
// edits away by 2 sequences; 8 contacts, 7 unsynced; its run touches at tick 5 (both bobs at 3); 25 units, the one
// solution [0, 1, 1, 0] (4 dead ends on 0, 8 on 1); the whole-horizon judgement synchronizes none.
// Every number was confirmed by the independent Python model (lead scripts g1901: model, fx, cx, cons, with a replica
// of `ProductSearch`'s odometer walk for the work units) on 2026-12-23.
// Explicit types, plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PendulumTimeglassCore

@Suite struct PendulumTimeglassCounterexampleTests {
    typealias Run = PendulumTimeglassRun
    typealias Level = PendulumTimeglassLevel

    // MARK: - Rule variants, written here from plain positions

    /// The first contact at `tick` of `rows` (pairs in order): a shared position, or, when `swaps` is true and
    /// `tick` > 0, an exchange of positions since the previous tick. Nil when no pair touches.
    static func contact(_ rows: [[Int]], tick: Int, swaps: Bool) -> (Int, Int)? {
        let now: [Int] = rows[tick]
        for first in 0..<now.count {
            for second in (first + 1)..<now.count {
                if now[first] == now[second] { return (first, second) }
                if swaps && tick > 0 {
                    let before: [Int] = rows[tick - 1]
                    if before[first] == now[second] && before[second] == now[first] { return (first, second) }
                }
            }
        }
        return nil
    }

    /// Whether every bob stands on its mark at `tick` of `rows`.
    static func aligned(_ level: Level, _ rows: [[Int]], tick: Int) -> Bool {
        for pendulum in 0..<level.marks.count where rows[tick][pendulum] != level.marks[pendulum] { return false }
        return true
    }

    /// The synchronizing tick of `rows` under a variant judgement, or nil: `swaps` false tests shared positions
    /// only; `wholeHorizon` true fails the run on a contact at any tick 0 … horizon, even after the alignment.
    static func variantSynced(_ level: Level, _ rows: [[Int]], swaps: Bool, wholeHorizon: Bool) -> Int? {
        let low: Int = level.window[0]
        let high: Int = level.window[1]
        if wholeHorizon {
            for tick in 0..<rows.count where Self.contact(rows, tick: tick, swaps: swaps) != nil { return nil }
        }
        for tick in 0..<rows.count {
            if Self.contact(rows, tick: tick, swaps: swaps) != nil { return nil }
            if tick >= low && tick <= high && Self.aligned(level, rows, tick: tick) { return tick }
        }
        return nil
    }

    /// Plain positions when a hold acts only on the loop's first pass (ticks 0 ..< loop), the rejected rule:
    /// own offset stepping with literal end reversal.
    static func firstPassRows(_ level: Level, _ schedule: TimeglassSchedule) -> [[Int]] {
        var offsets: [Int] = level.offsets
        var directions: [Int] = level.directions
        var row: [Int] = []
        for pendulum in 0..<offsets.count { row.append(level.pivots[pendulum] + offsets[pendulum]) }
        var rows: [[Int]] = [row]
        for tick in 0..<level.horizon {
            var held: [Int] = []
            if tick < level.loop && tick < schedule.holds.count { held = schedule.holds[tick] }
            row = []
            for pendulum in 0..<offsets.count {
                if !held.contains(pendulum) {
                    offsets[pendulum] += directions[pendulum]
                    let amplitude: Int = level.amplitudes[pendulum]
                    if offsets[pendulum] == amplitude || offsets[pendulum] == -amplitude {
                        directions[pendulum] = -directions[pendulum]
                    }
                }
                row.append(level.pivots[pendulum] + offsets[pendulum])
            }
            rows.append(row)
        }
        return rows
    }

    /// The schedules of `schedules` (as lines with their tick) that the variant judgement synchronizes.
    static func variantSolutions(_ level: Level, _ schedules: [TimeglassSchedule], swaps: Bool,
                                 wholeHorizon: Bool) -> [String] {
        var result: [String] = []
        for schedule in schedules {
            let rows: [[Int]] = TimeglassFixtures.plainPositions(level, schedule)
            if let tick = Self.variantSynced(level, rows, swaps: swaps, wholeHorizon: wholeHorizon) {
                result.append(schedule.line + " " + String(tick))
            }
        }
        result.sort()
        return result
    }

    // MARK: - Helpers

    /// The constraint-form values of `schedule` in `domainSizes` order: per free pendulum, per slot 0 ..< loop, 1
    /// when the pendulum is held in that slot.
    static func values(_ level: Level, _ schedule: TimeglassSchedule) -> [Int] {
        var result: [Int] = []
        for pendulum in level.freePendulums {
            for slot in 0..<level.loop {
                let held: Bool = slot < schedule.holds.count && schedule.holds[slot].contains(pendulum)
                result.append(held ? 1 : 0)
            }
        }
        return result
    }

    /// The schedule of `values`, recording an issue when the kernel refuses them.
    static func schedule(_ level: Level, _ values: [Int]) -> TimeglassSchedule {
        guard let result = Run.schedule(level, values: values) else {
            Issue.record("schedule(values: \(values)) refused")
            return level.startSchedule
        }
        return result
    }

    /// `toggle` applied to `schedule`, or nil (an issue is recorded) when it is not one of `moves(level, schedule)`.
    static func step(_ level: Level, _ schedule: TimeglassSchedule,
                     _ toggle: TimeglassToggle) -> TimeglassSchedule? {
        guard Run.moves(level, schedule).contains(toggle) else {
            Issue.record("\(toggle) not listed from \(schedule.line)")
            return nil
        }
        guard let next = Run.applied(level, schedule, toggle) else {
            Issue.record("listed \(toggle) refused from \(schedule.line)")
            return nil
        }
        return next
    }

    /// Breadth-first search over `moves` / `applied` from the start: the schedules in visit order, each reachable
    /// schedule's depth and the number of shortest toggle sequences reaching it.
    static func shortestPaths(_ level: Level) -> (order: [TimeglassSchedule], depths: [TimeglassSchedule: Int],
                                                   paths: [TimeglassSchedule: Int]) {
        let start: TimeglassSchedule = level.startSchedule
        var order: [TimeglassSchedule] = [start]
        var depths: [TimeglassSchedule: Int] = [start: 0]
        var paths: [TimeglassSchedule: Int] = [start: 1]
        var head: Int = 0
        while head < order.count {
            let schedule: TimeglassSchedule = order[head]
            head += 1
            let depth: Int = depths[schedule] ?? 0
            let count: Int = paths[schedule] ?? 0
            for toggle in Run.moves(level, schedule) {
                guard let next = Run.applied(level, schedule, toggle) else {
                    Issue.record("listed toggle refused: \(toggle)")
                    continue
                }
                if let known = depths[next] {
                    if known == depth + 1 { paths[next, default: 0] += count }
                } else {
                    depths[next] = depth + 1
                    paths[next] = count
                    order.append(next)
                }
            }
        }
        return (order, depths, paths)
    }

    /// Whether some bob never stands on its mark at a window tick of `rows` (constraint 0 on a full prefix).
    static func missesMark(_ level: Level, _ rows: [[Int]]) -> Bool {
        let low: Int = level.window[0]
        let high: Int = level.window[1]
        for pendulum in 0..<level.marks.count {
            var hit: Bool = false
            for tick in low...high where rows[tick][pendulum] == level.marks[pendulum] { hit = true }
            if !hit { return true }
        }
        return false
    }

    /// Checks every reachable schedule of `level`: the kernel's breadth-first order and depths equal the plain ones,
    /// its positions equal the plain positions, the physical judgement's text equals the plain judgement and the
    /// readout's, `judge` is `impossible` exactly on a certified level, `schedule(values:)` round-trips, the
    /// full-prefix `firstViolation` equals the plain one and is nil exactly on synced schedules (otherwise 0 when a
    /// bob misses its mark in the window, else 1), and `violates` is true exactly for those. Returns the physical
    /// judgements.
    static func judged(_ level: Level) -> [TimeglassSchedule: TimeglassJudgement] {
        let search: (order: [TimeglassSchedule], depths: [TimeglassSchedule: Int],
                     paths: [TimeglassSchedule: Int]) = Self.shortestPaths(level)
        let plainOrder: [TimeglassSchedule]? = TimeglassFixtures.plainReachable(level, limit: Level.digestLimit)
        #expect(plainOrder == search.order)
        #expect(TimeglassFixtures.plainDepths(level) == search.depths)
        var result: [TimeglassSchedule: TimeglassJudgement] = [:]
        for schedule in search.order {
            let line: String = schedule.line
            let rows: [[Int]] = TimeglassFixtures.plainPositions(level, schedule)
            #expect(Run.positions(level, schedule) == rows, "\(line)")
            let physical: TimeglassJudgement = Run.physicalJudge(level, schedule)
            let plain: String = TimeglassFixtures.plainJudge(level, schedule)
            #expect(physical.canonicalText == plain, "\(line)")
            #expect(Run.readout(level, schedule).judgement == physical, "\(line)")
            let judgement: TimeglassJudgement = Run.judge(level, schedule)
            let expectedJudgement: TimeglassJudgement = level.certifiedImpossible ? .impossible : physical
            #expect(judgement == expectedJudgement, "\(line)")
            let values: [Int] = Self.values(level, schedule)
            #expect(Run.schedule(level, values: values) == schedule, "\(line)")
            var synced: Bool = false
            if case .synced = physical { synced = true }
            let missing: Bool = Self.missesMark(level, rows)
            let failing: [Bool] = [missing, !synced]
            let expected: Int? = failing.firstIndex(of: true)
            let violation: Int? = Run.firstViolation(level, prefix: values)
            #expect(violation == expected, "\(line)")
            #expect(TimeglassFixtures.plainFirstViolation(level, prefix: values) == expected, "\(line)")
            #expect((violation == nil) == synced, "\(line)")
            for constraint in 0..<Run.constraintCount(level) {
                let violates: Bool = Run.violates(level, prefix: values, constraint: constraint)
                #expect(violates == failing[constraint], "\(line) constraint \(constraint)")
            }
            result[schedule] = physical
        }
        return result
    }

    /// How often each kind of outcome occurs: `synced`, `contact` or `unsynced`.
    static func kinds(_ judgements: [TimeglassSchedule: TimeglassJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values {
            switch judgement {
            case .synced:
                result["synced", default: 0] += 1
            case .contact:
                result["contact", default: 0] += 1
            case .unsynced:
                result["unsynced", default: 0] += 1
            case .impossible:
                Issue.record("a physical judgement reported impossible")
            }
        }
        return result
    }

    /// The schedules whose physical judgement is synced, as `<line> <judgement text>`, ascending.
    static func syncedLines(_ judgements: [TimeglassSchedule: TimeglassJudgement]) -> [String] {
        var result: [String] = []
        for (schedule, judgement) in judgements {
            if case .synced = judgement { result.append(schedule.line + " " + judgement.canonicalText) }
        }
        result.sort()
        return result
    }

    /// Every full assignment of the constraint form, in odometer order (last variable fastest): the kernel's and
    /// the plain `firstViolation` agree on each; returns the assignments that violate nothing.
    static func bruteForce(_ level: Level) -> [[Int]] {
        let sizes: [Int] = Run.domainSizes(level)
        var result: [[Int]] = []
        var values: [Int] = Array(repeating: 0, count: sizes.count)
        while true {
            let kernel: Int? = Run.firstViolation(level, prefix: values)
            let plain: Int? = TimeglassFixtures.plainFirstViolation(level, prefix: values)
            #expect(kernel == plain, "\(values)")
            if kernel == nil { result.append(values) }
            var position: Int = sizes.count - 1
            while position >= 0 && values[position] + 1 >= sizes[position] {
                values[position] = 0
                position -= 1
            }
            if position < 0 { break }
            values[position] += 1
        }
        return result
    }

    /// The search's work, solutions and dead ends per constraint.
    struct SearchResult {
        let work: Int
        let solutions: [[Int]]
        let deadEnds: [Int: Int]
    }

    /// An exhaustive `ProductSearch` with the constraint form `Run.firstViolation`, its refutation checked by
    /// `RefutationChecker` against `violates` and the kernel's physical judgement, its solutions compared with the
    /// brute-force enumeration of every full assignment.
    static func searchAndVerify(_ level: Level) throws -> SearchResult {
        let sizes: [Int] = Run.domainSizes(level)
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Run.firstViolation(level, prefix: prefix) },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == found.count)
        #expect(Self.bruteForce(level) == found)
        guard let refutation = outcome.refutation else {
            Issue.record("the search kept no refutation")
            return SearchResult(work: outcome.work, solutions: found, deadEnds: [:])
        }
        #expect(refutation.solutions == found)
        var deadEnds: [Int: Int] = [:]
        for entry in refutation.entries {
            if case .deadEnd(_, let constraint) = entry { deadEnds[constraint, default: 0] += 1 }
        }
        let solutions: Int = try RefutationChecker.verify(
            refutation,
            violates: { (prefix: [Int], constraint: Int) -> Bool in
                Run.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (values: [Int]) -> Bool in
                guard let schedule = Run.schedule(level, values: values) else { return false }
                if case .synced = Run.physicalJudge(level, schedule) { return true }
                return false
            })
        #expect(solutions == found.count)
        return SearchResult(work: outcome.work, solutions: found, deadEnds: deadEnds)
    }

    /// Applies `actions` to a fresh play of `level`, recording any rejection; returns the play.
    static func played(_ level: Level, _ actions: [PendulumTimeglassAction]) -> PendulumTimeglassPlay {
        var play: PendulumTimeglassPlay = PendulumTimeglassPlay(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    // MARK: - r03-g19-fx-small

    @Test func smallFixtureStartTouchesAtTickSixWithTwelveMoves() throws {
        let level: Level = try TimeglassFixtures.fxSmall()
        #expect(level.id == "r03-g19-fx-small")
        #expect(!level.certifiedImpossible)
        let start: TimeglassSchedule = level.startSchedule
        #expect(start == TimeglassFixtures.schedule([[], [], [], []]))
        #expect(Run.moves(level, start).count == 12)
        #expect(TimeglassFixtures.plainToggles(level).count == 12)
        let expected: TimeglassJudgement = .contact(tick: 6, first: 0, second: 1)
        #expect(Run.judge(level, start) == expected)
        #expect(expected.canonicalText == "contact:6:0,1")
        #expect(TimeglassFixtures.plainJudge(level, start) == "contact:6:0,1")
        // Bobs 0 and 1 stand at 6 and 4 at tick 5, then share position 5 at tick 6.
        let readout: TimeglassReadout = Run.readout(level, start)
        #expect(readout.ticks.count == 17)
        #expect(readout.ticks[5].positions == [6, 4, 9])
        #expect(readout.ticks[6].positions == [5, 5, 10])
        #expect(readout.ticks[6].contact == BodyContact(first: 0, second: 1, swapped: false))
        let play: PendulumTimeglassPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "failedCommit:contact:6:0,1")
    }

    @Test func smallFixtureSyncsExactlyOneOfFourThousandNinetySixSchedules() throws {
        let level: Level = try TimeglassFixtures.fxSmall()
        let judgements: [TimeglassSchedule: TimeglassJudgement] = Self.judged(level)
        #expect(judgements.count == 4_096)
        #expect(Self.syncedLines(judgements) == ["-|-|2|1,2 synced:11"])
        let expectedKinds: [String: Int] = ["synced": 1, "contact": 3_775, "unsynced": 320]
        #expect(Self.kinds(judgements) == expectedKinds)
        let solution: TimeglassSchedule = TimeglassFixtures.schedule([[], [], [2], [1, 2]])
        #expect(solution.line == "-|-|2|1,2")
        #expect(Run.judge(level, solution) == .synced(tick: 11))
        let rows: [[Int]] = TimeglassFixtures.plainPositions(level, solution)
        #expect(level.marks == [8, 4, 10])
        #expect(rows[11] == [8, 4, 10])
    }

    @Test func smallFixtureFewestEditsIsThreeWithSixShortestSequences() throws {
        let level: Level = try TimeglassFixtures.fxSmall()
        #expect(level.budget == 6)
        let search: (order: [TimeglassSchedule], depths: [TimeglassSchedule: Int],
                     paths: [TimeglassSchedule: Int]) = Self.shortestPaths(level)
        #expect(search.order.count == 4_096)
        var farthest: Int = 0
        var withinBudget: Int = 0
        for depth in search.depths.values {
            farthest = max(farthest, depth)
            if depth <= level.budget { withinBudget += 1 }
        }
        #expect(farthest == 12)
        #expect(withinBudget == 2_510)
        let solution: TimeglassSchedule = TimeglassFixtures.schedule([[], [], [2], [1, 2]])
        #expect(search.depths[solution] == 3)
        #expect(search.paths[solution] == 6)
        // The witness: p1 in slot 3, p2 in slots 2 and 3; 6 = 3! orders.
        let witness: [TimeglassToggle] = [TimeglassToggle(pendulum: 1, slot: 3), TimeglassToggle(pendulum: 2, slot: 2),
                                          TimeglassToggle(pendulum: 2, slot: 3)]
        var schedule: TimeglassSchedule = level.startSchedule
        for toggle in witness {
            guard let next = Self.step(level, schedule, toggle) else { return }
            schedule = next
        }
        #expect(schedule == solution)
        let play: PendulumTimeglassPlay = Self.played(level, [
            .toggle(pendulum: "p1", slot: 3, tick: 1), .toggle(pendulum: "p2", slot: 2, tick: 2),
            .toggle(pendulum: "p2", slot: 3, tick: 3), .commit(tick: 4)])
        #expect(play.schedule == solution)
        #expect(play.edits == 3)
        #expect(play.outcome.canonicalText == "solved")
    }

    @Test func smallFixtureProductSearchFindsTheOneSolution() throws {
        let level: Level = try TimeglassFixtures.fxSmall()
        let sizes: [Int] = Array(repeating: 2, count: 12)
        #expect(Run.domainSizes(level) == sizes)
        #expect(Run.constraintCount(level) == 2)
        let result: SearchResult = try Self.searchAndVerify(level)
        let setting: [Int] = [0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 1, 1]
        #expect(result.solutions == [setting])
        // Work units and dead ends: predicted by a replica of the odometer walk over the model's constraint form.
        #expect(result.work == 1_351)
        #expect(result.deadEnds == [0: 87, 1: 588])
        #expect(Self.schedule(level, setting) == TimeglassFixtures.schedule([[], [], [2], [1, 2]]))
    }

    @Test func smallFixtureWholeHorizonJudgementWouldSyncNone() throws {
        let level: Level = try TimeglassFixtures.fxSmall()
        let order: [TimeglassSchedule] = Self.shortestPaths(level).order
        let whole: [String] = Self.variantSolutions(level, order, swaps: true, wholeHorizon: true)
        #expect(whole.isEmpty)
        // The solution's bobs 0 and 1 swap between ticks 13 (6, 5) and 14 (5, 6), after the alignment at 11.
        let solution: TimeglassSchedule = TimeglassFixtures.schedule([[], [], [2], [1, 2]])
        let rows: [[Int]] = TimeglassFixtures.plainPositions(level, solution)
        #expect(rows[13] == [6, 5, 9])
        #expect(rows[14] == [5, 6, 8])
        let readout: TimeglassReadout = Run.readout(level, solution)
        #expect(readout.ticks[14].contact == BodyContact(first: 0, second: 1, swapped: true))
        #expect(readout.judgement == .synced(tick: 11))
        // Shared positions only changes nothing on the fixture.
        let noSwap: [String] = Self.variantSolutions(level, order, swaps: false, wholeHorizon: false)
        #expect(noSwap == ["-|-|2|1,2 11"])
    }

    // MARK: - Counterexample 1: a swap is a contact (SC-R03G1901-007)

    @Test func swapSyncsNoneOfSixteenSchedules() throws {
        let level: Level = try TimeglassFixtures.cxSwap()
        #expect(level.id == "r03-g19-cx-swap")
        #expect(level.certifiedImpossible)
        #expect(Run.domainSizes(level) == [2, 2, 2, 2])
        let judgements: [TimeglassSchedule: TimeglassJudgement] = Self.judged(level)
        #expect(judgements.count == 16)
        #expect(Self.syncedLines(judgements).isEmpty)
        let expectedKinds: [String: Int] = ["contact": 13, "unsynced": 3]
        #expect(Self.kinds(judgements) == expectedKinds)
        let start: TimeglassSchedule = level.startSchedule
        let expected: TimeglassJudgement = .contact(tick: 3, first: 0, second: 1)
        #expect(Run.physicalJudge(level, start) == expected)
        #expect(TimeglassFixtures.plainJudge(level, start) == "contact:3:0,1")
        // The bobs pass through each other: (1, 2) at tick 2, (2, 1) at tick 3, never one shared position.
        let readout: TimeglassReadout = Run.readout(level, start)
        #expect(readout.ticks[2].positions == [1, 2])
        #expect(readout.ticks[3].positions == [2, 1])
        #expect(readout.ticks[2].contact == nil)
        #expect(readout.ticks[3].contact == BodyContact(first: 0, second: 1, swapped: true))
    }

    @Test func swapProductSearchFindsNothingAndTheRefutationHolds() throws {
        let level: Level = try TimeglassFixtures.cxSwap()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        #expect(result.work == 19)
        #expect(result.deadEnds == [0: 4, 1: 6])
    }

    @Test func swapCertifiedImpossibleCommitReportsImpossible() throws {
        let level: Level = try TimeglassFixtures.cxSwap()
        #expect(Run.judge(level, level.startSchedule) == .impossible)
        let play: PendulumTimeglassPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "impossible")
        // `certifiedImpossible` is not a constraint: the start's full prefix fails because bob 0 never reaches its
        // mark 2 in the window (positions 3, 4, 5, 4 at ticks 4 … 7) and because the run touches before any alignment.
        let values: [Int] = Self.values(level, level.startSchedule)
        #expect(values == [0, 0, 0, 0])
        #expect(Run.firstViolation(level, prefix: values) == 0)
        #expect(Run.violates(level, prefix: values, constraint: 0))
        #expect(Run.violates(level, prefix: values, constraint: 1))
    }

    @Test func swapSharedPositionsOnlyWouldSyncTwo() throws {
        let level: Level = try TimeglassFixtures.cxSwap()
        let order: [TimeglassSchedule] = Self.shortestPaths(level).order
        #expect(order.count == 16)
        let noSwap: [String] = Self.variantSolutions(level, order, swaps: false, wholeHorizon: false)
        #expect(noSwap == ["-|0,1 5", "0,1|- 6"])
    }

    // MARK: - Counterexample 2: a hold repeats with the loop

    @Test func repeatSyncsNoneOfFourSchedules() throws {
        let level: Level = try TimeglassFixtures.cxRepeat()
        #expect(level.id == "r03-g19-cx-repeat")
        #expect(level.certifiedImpossible)
        #expect(Run.domainSizes(level) == [2, 2])
        let judgements: [TimeglassSchedule: TimeglassJudgement] = Self.judged(level)
        #expect(judgements.count == 4)
        #expect(Self.syncedLines(judgements).isEmpty)
        let expectedKinds: [String: Int] = ["unsynced": 4]
        #expect(Self.kinds(judgements) == expectedKinds)
        let start: TimeglassSchedule = level.startSchedule
        #expect(Run.physicalJudge(level, start) == .unsynced)
        #expect(TimeglassFixtures.plainJudge(level, start) == "unsynced")
        #expect(Run.readout(level, start).ticks[5].positions == [0])
        #expect(TimeglassFixtures.plainPositions(level, start)[5] == [0])
        #expect(level.marks == [1])
        let play: PendulumTimeglassPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "impossible")
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        #expect(result.work == 7)
        #expect(result.deadEnds == [0: 4])
    }

    @Test func repeatFirstPassOnlyHoldsWouldSyncTwo() throws {
        let level: Level = try TimeglassFixtures.cxRepeat()
        let order: [TimeglassSchedule] = Self.shortestPaths(level).order
        var synced: [String] = []
        for schedule in order {
            let rows: [[Int]] = Self.firstPassRows(level, schedule)
            if let tick = Self.variantSynced(level, rows, swaps: true, wholeHorizon: false) {
                synced.append(schedule.line + " " + String(tick))
            }
        }
        synced.sort()
        #expect(synced == ["-|0 5", "0|- 5"])
        // Unheld, the variant agrees with the rule: the bob stands at 0 at tick 5.
        let free: [[Int]] = Self.firstPassRows(level, level.startSchedule)
        #expect(free == TimeglassFixtures.plainPositions(level, level.startSchedule))
    }

    // MARK: - Counterexample 3: a contact after the alignment does not count

    @Test func afterSyncsExactlyOneOfSixteenSchedulesTwoEditsAway() throws {
        let level: Level = try TimeglassFixtures.cxAfter()
        #expect(level.id == "r03-g19-cx-after")
        #expect(!level.certifiedImpossible)
        let start: TimeglassSchedule = level.startSchedule
        #expect(Run.physicalJudge(level, start) == .unsynced)
        #expect(TimeglassFixtures.plainJudge(level, start) == "unsynced")
        let judgements: [TimeglassSchedule: TimeglassJudgement] = Self.judged(level)
        #expect(judgements.count == 16)
        #expect(Self.syncedLines(judgements) == ["1|0 synced:3"])
        let expectedKinds: [String: Int] = ["synced": 1, "contact": 8, "unsynced": 7]
        #expect(Self.kinds(judgements) == expectedKinds)
        let solution: TimeglassSchedule = TimeglassFixtures.schedule([[1], [0]])
        let search: (order: [TimeglassSchedule], depths: [TimeglassSchedule: Int],
                     paths: [TimeglassSchedule: Int]) = Self.shortestPaths(level)
        #expect(search.depths[solution] == 2)
        #expect(search.paths[solution] == 2)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[0, 1, 1, 0]])
        #expect(result.work == 25)
        #expect(result.deadEnds == [0: 4, 1: 8])
        let play: PendulumTimeglassPlay = Self.played(level, [
            .toggle(pendulum: "p1", slot: 0, tick: 1), .toggle(pendulum: "p0", slot: 1, tick: 2), .commit(tick: 3)])
        #expect(play.outcome.canonicalText == "solved")
    }

    @Test func afterSolutionTouchesLaterAndTheWholeHorizonJudgementSyncsNone() throws {
        let level: Level = try TimeglassFixtures.cxAfter()
        let solution: TimeglassSchedule = TimeglassFixtures.schedule([[1], [0]])
        let readout: TimeglassReadout = Run.readout(level, solution)
        #expect(readout.judgement == .synced(tick: 3))
        #expect(readout.ticks[3].positions == [4, 2])
        // Both bobs stand at 3 at tick 5, after the alignment.
        #expect(readout.ticks[5].positions == [3, 3])
        #expect(readout.ticks[5].contact == BodyContact(first: 0, second: 1, swapped: false))
        var later: Int = 0
        for tick in readout.ticks where tick.tick > 3 && tick.contact != nil { later += 1 }
        #expect(later >= 1)
        let order: [TimeglassSchedule] = Self.shortestPaths(level).order
        let whole: [String] = Self.variantSolutions(level, order, swaps: true, wholeHorizon: true)
        #expect(whole.isEmpty)
    }
}
