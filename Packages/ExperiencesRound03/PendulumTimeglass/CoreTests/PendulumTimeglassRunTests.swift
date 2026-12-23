// PendulumTimeglassRunTests — feature R03-G19-01 T-R03G1901-009 (FR-R03G1901-004 … 007, 010, 011; SC-R03G1901-004,
// 008; spec decisions 1 … 7; research S2 … S4, S6; analyze amendment I3). The pendulum ids; every tick's positions,
// held flags and first contact and the judgement against the independent evaluation of `TimeglassFixtures` (its own
// offset stepping with a literal end reversal, `t % loop` and pairwise scan) on every schedule of the fixture and the
// three counterexamples and on 200 schedules of r03-g19-wide; the named judgements; the prefix-sound constraint form
// (equal to a brute-force check of the decided pendulums on every prefix); the moves and their application; malformed
// schedules; the readout hash; the judgement digest and the descriptions.
//
// Predictions of the independent model (model.py, cons.py and pins.py, outside the repository, 2026-12-23):
// - r03-g19-fx-small: the start run 7,5,8; 8,4,9; 9,5,10; 8,6,9; 7,5,8; 6,4,9; 5,5,10; … (contact:6:0,1, bobs 0 and 1
//   both at 5); the solution -|-|2|1,2 reads synced:11 (8, 4, 10 at tick 11) and its run swaps bobs 0 and 1 between
//   ticks 13 and 14 (6, 5 then 5, 6); 4,096 schedules; one solution [0,0,0,0, 0,0,0,1, 0,0,1,1].
// - r03-g19-cx-swap: the start swaps bobs 0 and 1 between ticks 2 and 3 (1, 2 then 2, 1), contact:3:0,1; no solution.
// - r03-g19-cx-repeat: unsynced (the bob at 0 at tick 5); no solution. r03-g19-cx-after: unsynced at the start; one
//   solution [0, 1, 1, 0] (holds 1|0, synced:3). r03-g19-locked: 13 solutions of its six variables.
// - The readout hashes of the fixture's start 6a386405…2827602a9 and solution 3adfb972…25b831ec8 and the judgement
//   digests of r03-g19-fx-small 1db60725…31ed4c41d (4,096 schedules), r03-g19-cx-swap f1d7560c…7b0428581f6 and
//   r03-g19-cx-after 01686105…5b467abd (16 each), all over the texts written in this file; quad and wide have no
//   digest (more than 4,096 schedules). The lead compares the printed values with the full predictions (research S7).
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed hash and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PendulumTimeglassCore

@Suite struct PendulumTimeglassRunTests {
    typealias Level = PendulumTimeglassLevel
    typealias Run = PendulumTimeglassRun
    typealias F = TimeglassFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g19-fx-small start. "RECORD" until the lead pins the value printed by two
    /// agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedStartReadout: String =
        "6a386405239166513b24ba471ab0ecddc1659abd1f26ca31630842d2827602a9"

    /// The pinned readout hash of the r03-g19-fx-small solution. "RECORD" likewise.
    static let pinnedSolutionReadout: String =
        "3adfb972f8e119137762fd652ec79c70f4589e871edc9e9874b93f925b831ec8"

    /// The pinned judgement digest of r03-g19-fx-small (4,096 reachable schedules). "RECORD" likewise.
    static let pinnedSmallDigest: String =
        "1db60725aafa8b19f51110784557032d18121ef21498058456de79731ed4c41d"

    /// The pinned judgement digest of r03-g19-cx-swap (16 reachable schedules). "RECORD" likewise.
    static let pinnedSwapDigest: String =
        "f1d7560ce748c4d1755097c341ec84f80925d19267a758b62af0b0b7428581f6"

    /// The pinned judgement digest of r03-g19-cx-after (16 reachable schedules). "RECORD" likewise.
    static let pinnedAfterDigest: String =
        "01686105f81e737d86a69ea6a7848885178b31da028fc5c0f284e4523b467abd"

    // MARK: Independent helpers

    /// Every 0/1 vector of length `count`, in lexicographic order (the last entry fastest); one empty vector for 0.
    static func vectors(_ count: Int) -> [[Int]] {
        var result: [[Int]] = []
        var current: [Int] = Array(repeating: 0, count: count)
        while true {
            result.append(current)
            var position: Int = count - 1
            while position >= 0 && current[position] == 1 {
                current[position] = 0
                position -= 1
            }
            if position < 0 { return result }
            current[position] = 1
        }
    }

    /// The number of differences between the kernel and the independent evaluation at `schedule`: the positions,
    /// every tick's positions, held flags and first contact, the readout's judgement, `physicalJudge` and `judge`.
    static func mismatches(_ level: Level, _ schedule: TimeglassSchedule) -> Int {
        var count: Int = 0
        let rows: [[Int]] = F.plainPositions(level, schedule)
        let held: [[Bool]] = F.plainHeld(level, schedule)
        if Run.positions(level, schedule) != rows { count += 1 }
        let shown: TimeglassReadout = Run.readout(level, schedule)
        if shown.ticks.count != level.horizon + 1 { return count + 1 }
        for tick in 0..<shown.ticks.count {
            let entry: TimeglassTick = shown.ticks[tick]
            if entry.tick != tick || entry.positions != rows[tick] || entry.held != held[tick] { count += 1 }
            let plain: (first: Int, second: Int, swapped: Bool)? = F.plainContact(rows, tick: tick)
            if let expected = plain {
                let contact: BodyContact = BodyContact(first: expected.first, second: expected.second,
                                                       swapped: expected.swapped)
                if entry.contact != contact { count += 1 }
            } else if entry.contact != nil {
                count += 1
            }
        }
        let text: String = F.plainJudge(level, schedule)
        if shown.judgement.canonicalText != text { count += 1 }
        if Run.physicalJudge(level, schedule).canonicalText != text { count += 1 }
        if Run.judge(level, schedule).canonicalText != F.plainVerdict(level, schedule) { count += 1 }
        return count
    }

    /// The readout text of the contract written independently: the line header, every pendulum, the plain schedule
    /// line, every tick's plain positions and the plain judgement.
    static func plainReadoutText(_ level: Level, _ schedule: TimeglassSchedule) -> String {
        var pendulums: [String] = []
        for k in 0..<level.pivots.count {
            var part: String = String(k) + ":" + String(level.pivots[k]) + "," + String(level.amplitudes[k]) + ","
            part += String(level.offsets[k]) + "," + String(level.directions[k]) + "m" + String(level.marks[k])
            if level.locked.contains(k) { part += "l" }
            pendulums.append(part)
        }
        var ticks: [String] = []
        for row in F.plainPositions(level, schedule) {
            var values: [String] = []
            for value in row { values.append(String(value)) }
            ticks.append(values.joined(separator: ","))
        }
        let window: String = String(level.window[0]) + "," + String(level.window[1])
        var text: String = "line " + String(level.width) + " loop " + String(level.loop) + " horizon "
        text += String(level.horizon) + " window " + window + "\n"
        text += "pendulums " + pendulums.joined(separator: ";") + "\n"
        text += "holds " + F.plainLine(schedule) + "\n"
        text += "ticks " + ticks.joined(separator: ";") + "\n"
        text += "judgement " + F.plainJudge(level, schedule) + "\n"
        return text
    }

    /// The digest text of the plain breadth-first walk ("<line> <verdict>" + LF per schedule) and the schedule count,
    /// or nil above `limit`.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, states: Int)? {
        guard let reached = F.plainReachable(level, limit: limit) else { return nil }
        var text: String = ""
        for schedule in reached { text += F.plainLine(schedule) + " " + F.plainVerdict(level, schedule) + "\n" }
        return (text, reached.count)
    }

    /// The whole words of `text` (split on every non-letter).
    static func words(_ text: String) -> [String] {
        text.split(whereSeparator: { !$0.isLetter }).map { String($0) }
    }

    // MARK: Pendulum ids

    @Test func pendulumIDsRoundTripAndRefuseNonCanonicalText() throws {
        let levels: [Level] = [try F.fxSmall(), try F.quad(), try F.locked()]
        for level in levels {
            var ids: Set<String> = []
            for k in 0..<level.pendulumCount {
                let expected: String = "p" + String(k)
                #expect(Run.pendulumID(level, pendulum: k) == expected, "\(level.id) pendulum \(k)")
                #expect(Run.pendulum(level, id: expected) == k, "\(level.id) \(expected) round-trips")
                ids.insert(expected)
            }
            #expect(ids.count == level.pendulumCount, "\(level.id): one id per pendulum")
            #expect(Run.pendulumID(level, pendulum: -1) == nil, "\(level.id) pendulum −1")
            #expect(Run.pendulumID(level, pendulum: level.pendulumCount) == nil, "\(level.id) past the pendulums")
        }
        let small: Level = levels[0]
        let accepted: [String] = ["p0", "p1", "p2"]
        for index in 0..<accepted.count { #expect(Run.pendulum(small, id: accepted[index]) == index) }
        let refused: [String] = ["p3", "p01", "p-1", "p+1", "P1", "p", "s1", "", " p1", "p1 ", "pp1", "p 1", "x"]
        for text in refused { #expect(Run.pendulum(small, id: text) == nil, "\(text) is refused") }
        let quad: Level = levels[1]
        #expect(Run.pendulum(quad, id: "p3") == 3 && Run.pendulum(quad, id: "p4") == nil, "four pendulums")
        let locked: Level = levels[2]
        #expect(Run.pendulum(locked, id: "p1") == 1, "a locked pendulum keeps its id")
    }

    // MARK: Runs

    @Test func everyScheduleOfFourLevelsMatchesTheIndependentEvaluation() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxSwap(), try F.cxRepeat(), try F.cxAfter()]
        let expectedCounts: [Int] = [4_096, 16, 4, 16]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let every: [TimeglassSchedule] = F.plainAllSchedules(level)
            #expect(every.count == expectedCounts[position], "\(level.id) schedules")
            #expect(Set(every).count == every.count, "\(level.id) schedules are distinct")
            var count: Int = 0
            for schedule in every { count += Self.mismatches(level, schedule) }
            #expect(count == 0, "\(level.id): positions, held flags, contacts and judgements equal the plain run")
        }
    }

    @Test func pseudoRandomSchedulesOfTheWideLevelMatchTheIndependentEvaluation() throws {
        let wide: Level = try F.wide()
        var generator: F.LCG = F.LCG(seed: 1)
        var count: Int = 0
        var distinct: Set<TimeglassSchedule> = []
        for _ in 0..<200 {
            var holds: [[Int]] = []
            for _ in 0..<wide.loop {
                var listed: [Int] = []
                for k in 0..<wide.pendulumCount {
                    let bit: Int = generator.next(below: 2)
                    if bit == 1 { listed.append(k) }
                }
                holds.append(listed)
            }
            let schedule: TimeglassSchedule = F.schedule(holds)
            distinct.insert(schedule)
            count += Self.mismatches(wide, schedule)
        }
        #expect(count == 0, "r03-g19-wide: 200 schedules from the LCG (seed 1)")
        #expect(distinct.count > 100, "the sequence varies")
        for level in try F.fixtures() {
            #expect(Self.mismatches(level, level.startSchedule) == 0, "\(level.id) start")
        }
    }

    @Test func theFixtureStartRunEqualsTheModel() throws {
        let small: Level = try F.fxSmall()
        let rows: [[Int]] = Run.positions(small, small.startSchedule)
        #expect(rows.count == 17, "ticks 0 … 16")
        let expected: [[Int]] = [[7, 5, 8], [8, 4, 9], [9, 5, 10], [8, 6, 9], [7, 5, 8], [6, 4, 9], [5, 5, 10],
                                 [6, 6, 9]]
        for tick in 0..<expected.count { #expect(rows[tick] == expected[tick], "tick \(tick)") }
        #expect(rows[6] == [5, 5, 10], "tick 6: bobs 0 and 1 both at 5")
        for tick in 0..<rows.count { #expect(rows[tick] == rows[tick % 8], "the empty schedule repeats every 8") }
    }

    // MARK: Judgements

    @Test func namedJudgementsMatchTheIndependentEvaluation() throws {
        let small: Level = try F.fxSmall()
        let solution: TimeglassSchedule = F.fxSolution
        #expect(Run.judge(small, solution) == .synced(tick: 11))
        #expect(Run.judge(small, solution).canonicalText == "synced:11")
        let solved: TimeglassReadout = Run.readout(small, solution)
        #expect(solved.ticks[11].positions == [8, 4, 10], "every bob on its mark at tick 11")
        #expect(solved.ticks[11].held == [false, false, true], "p2 held during the step from tick 10 (slot 2)")
        for tick in 0...13 { #expect(solved.ticks[tick].contact == nil, "no contact at tick \(tick)") }
        #expect(solved.ticks[13].positions == [6, 5, 9] && solved.ticks[14].positions == [5, 6, 8])
        let swap: BodyContact = BodyContact(first: 0, second: 1, swapped: true)
        #expect(solved.ticks[14].contact == swap, "bobs 0 and 1 swap after the synchronization")
        #expect(solved.ticks.count == 17, "the readout covers the whole run")

        let start: TimeglassReadout = Run.readout(small, small.startSchedule)
        #expect(start.judgement == .contact(tick: 6, first: 0, second: 1))
        #expect(start.judgement.canonicalText == "contact:6:0,1")
        #expect(start.ticks[6].contact == BodyContact(first: 0, second: 1, swapped: false), "a shared position")
        #expect(start.ticks[0].held == [false, false, false], "nothing is held before tick 0")

        let cxSwap: Level = try F.cxSwap()
        let swapRun: TimeglassReadout = Run.readout(cxSwap, cxSwap.startSchedule)
        #expect(swapRun.ticks[2].positions == [1, 2] && swapRun.ticks[3].positions == [2, 1])
        #expect(swapRun.ticks[3].contact == swap, "counterexample 1 swaps between ticks 2 and 3")
        #expect(Run.physicalJudge(cxSwap, cxSwap.startSchedule) == .contact(tick: 3, first: 0, second: 1))
        #expect(Run.judge(cxSwap, cxSwap.startSchedule) == .impossible, "the certified flag answers first")
        #expect(swapRun.judgement == .contact(tick: 3, first: 0, second: 1), "the readout is physical")

        let cxRepeat: Level = try F.cxRepeat()
        #expect(Run.physicalJudge(cxRepeat, cxRepeat.startSchedule) == .unsynced)
        #expect(Run.judge(cxRepeat, cxRepeat.startSchedule).canonicalText == "impossible")
        #expect(Run.positions(cxRepeat, cxRepeat.startSchedule)[5] == [0], "the bob at 0 at tick 5")

        let cxAfter: Level = try F.cxAfter()
        #expect(Run.judge(cxAfter, cxAfter.startSchedule) == .unsynced)
        #expect(Run.judge(cxAfter, cxAfter.startSchedule).canonicalText == "unsynced")
        let afterSolution: TimeglassSchedule = F.schedule([[1], [0]])
        #expect(Run.judge(cxAfter, afterSolution) == .synced(tick: 3))
        #expect(Run.positions(cxAfter, afterSolution)[5] == [3, 3], "a contact after the synchronized tick")

        let frozen: TimeglassSchedule = F.schedule([[0, 1, 2], [0, 1, 2], [0, 1, 2], [0, 1, 2]])
        let still: [[Int]] = Run.positions(small, frozen)
        for tick in 0..<still.count { #expect(still[tick] == [7, 5, 8], "a full freeze repeats the start at \(tick)") }
        #expect(Run.judge(small, frozen) == .unsynced)
        let frozenRun: TimeglassReadout = Run.readout(small, frozen)
        #expect(frozenRun.ticks[16].held == [true, true, true])

        let pair: Level = try F.pair()
        #expect(Run.judge(pair, pair.startSchedule) == .contact(tick: 4, first: 0, second: 1))
        let locked: Level = try F.locked()
        #expect(Run.judge(locked, locked.startSchedule) == .unsynced)

        let named: [(level: Level, schedule: TimeglassSchedule)] = [
            (small, solution), (small, small.startSchedule), (cxSwap, cxSwap.startSchedule),
            (cxRepeat, cxRepeat.startSchedule), (cxAfter, cxAfter.startSchedule), (cxAfter, afterSolution),
            (small, frozen), (pair, pair.startSchedule), (locked, locked.startSchedule),
        ]
        #expect(named.count >= 8, "at least 8 fixed schedules (SC-R03G1901-004)")
        for entry in named {
            #expect(Self.mismatches(entry.level, entry.schedule) == 0, "\(entry.level.id) \(entry.schedule.line)")
        }
        let texts: [String] = [TimeglassJudgement.synced(tick: 11).canonicalText,
                               TimeglassJudgement.contact(tick: 6, first: 0, second: 1).canonicalText,
                               TimeglassJudgement.unsynced.canonicalText, TimeglassJudgement.impossible.canonicalText]
        #expect(texts == ["synced:11", "contact:6:0,1", "unsynced", "impossible"])
    }

    // MARK: Constraint form

    @Test func domainSizesAndSchedules() throws {
        let small: Level = try F.fxSmall()
        #expect(Run.constraintCount(small) == 2)
        #expect(Run.domainSizes(small) == Array(repeating: 2, count: 12), "twelve 2s")
        #expect(Run.domainSizes(try F.cxSwap()) == [2, 2, 2, 2])
        #expect(Run.domainSizes(try F.cxRepeat()) == [2, 2])
        #expect(Run.domainSizes(try F.cxAfter()) == [2, 2, 2, 2])
        let locked: Level = try F.locked()
        #expect(Run.domainSizes(locked) == Array(repeating: 2, count: 6), "two free pendulums, three slots")
        let solutionValues: [Int] = [0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 1, 1]
        #expect(Run.schedule(small, values: solutionValues) == F.fxSolution)
        #expect(Run.schedule(small, values: Array(repeating: 0, count: 12)) == small.startSchedule)
        let all: [Int] = Array(repeating: 1, count: 12)
        #expect(Run.schedule(small, values: all) == F.schedule([[0, 1, 2], [0, 1, 2], [0, 1, 2], [0, 1, 2]]))
        #expect(Run.schedule(locked, values: Array(repeating: 0, count: 6)) == locked.startSchedule, "p1 stays held")
        #expect(Run.schedule(locked, values: [1, 0, 0, 0, 0, 1]) == F.schedule([[0, 1], [], [2]]))
        var wrong: [Int] = solutionValues
        wrong[3] = 2
        #expect(Run.schedule(small, values: wrong) == nil, "a value 2 is outside its domain")
        wrong[3] = -1
        #expect(Run.schedule(small, values: wrong) == nil, "a value −1 is outside its domain")
        #expect(Run.schedule(small, values: Array(solutionValues.dropLast())) == nil, "one value short")
        #expect(Run.schedule(small, values: solutionValues + [0]) == nil, "one value too many")
    }

    @Test func constraintFormEqualsTheDecidedPendulumsOnEveryPrefix() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxSwap(), try F.cxRepeat(), try F.cxAfter(), try F.locked()]
        let expectedSolutions: [Int] = [1, 0, 0, 1, 13]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let sizes: [Int] = Run.domainSizes(level)
            var solutions: [[Int]] = []
            var inexact: Int = 0
            var different: Int = 0
            var unreported: Int = 0
            for cut in 0...sizes.count {
                for prefix in Self.vectors(cut) {
                    let first: Int? = Run.firstViolation(level, prefix: prefix)
                    if first != F.plainFirstViolation(level, prefix: prefix) { different += 1 }
                    let flags: [Bool] = F.plainFlags(level, prefix: prefix)
                    for constraint in 0..<2 {
                        let violated: Bool = Run.violates(level, prefix: prefix, constraint: constraint)
                        if violated != flags[constraint] { different += 1 }
                    }
                    if let reported = first, !Run.violates(level, prefix: prefix, constraint: reported) {
                        unreported += 1
                    }
                    guard cut == sizes.count else { continue }
                    let schedule: TimeglassSchedule = F.plainSchedule(level, values: prefix)
                    let synced: Bool = F.plainJudge(level, schedule).hasPrefix("synced:")
                    if synced { solutions.append(prefix) }
                    if (first == nil) != synced { inexact += 1 }
                    if Run.schedule(level, values: prefix) != schedule { different += 1 }
                }
            }
            #expect(solutions.count == expectedSolutions[position], "\(level.id) solutions")
            #expect(different == 0, "\(level.id): equal to the brute-force check of the decided pendulums")
            #expect(inexact == 0, "\(level.id): a full prefix is refuted exactly when it is not synced")
            #expect(unreported == 0, "\(level.id): violates is true for every reported constraint")
        }
    }

    @Test func noPrefixOfASolutionIsRefuted() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxAfter(), try F.locked(), try F.solo(), try F.pair(),
                               try F.tight()]
        let expectedSolutions: [Int] = [1, 1, 13, 2, 5, 1]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let sizes: [Int] = Run.domainSizes(level)
            var refuted: Int = 0
            var solving: Int = 0
            for values in Self.vectors(sizes.count) {
                let schedule: TimeglassSchedule = F.plainSchedule(level, values: values)
                guard F.plainJudge(level, schedule).hasPrefix("synced:") else { continue }
                solving += 1
                for cut in 0...sizes.count where Run.firstViolation(level, prefix: Array(values[0..<cut])) != nil {
                    refuted += 1
                }
            }
            #expect(solving == expectedSolutions[position], "\(level.id) solutions")
            #expect(refuted == 0, "\(level.id): \(solving) solutions, no prefix refuted")
        }
    }

    @Test func constraintFormSpotChecks() throws {
        let small: Level = try F.fxSmall()
        #expect(Run.firstViolation(small, prefix: []) == nil, "nothing decided")
        #expect(Run.firstViolation(small, prefix: [0, 0, 0, 0]) == nil, "p0 unheld reaches its mark alone")
        #expect(Run.firstViolation(small, prefix: [1, 1, 1, 1]) == 0, "p0 frozen at 7 never reaches 8")
        #expect(Run.firstViolation(small, prefix: [0, 0, 0, 0, 0, 0, 0, 0]) == 1, "p0 and p1 meet at tick 6")
        #expect(Run.firstViolation(small, prefix: [0, 0, 0, 0, 0, 0, 0, 1]) == nil, "p1 held in slot 3")
        let solution: [Int] = [0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 1, 1]
        #expect(Run.firstViolation(small, prefix: solution) == nil, "the solution")
        #expect(Run.firstViolation(small, prefix: solution + [5]) == nil, "entries past the variables are ignored")
        #expect(Run.firstViolation(small, prefix: [2, 0, 0, 0]) == nil, "2 leaves p0 undecided")
        #expect(Run.firstViolation(small, prefix: [0, 0, 0]) == nil, "three values leave p0 undecided")
        #expect(Run.violates(small, prefix: [1, 1, 1, 1], constraint: 0))
        #expect(Run.violates(small, prefix: [1, 1, 1, 1], constraint: 1), "a pendulum off its mark never aligns")
        #expect(!Run.violates(small, prefix: [], constraint: 2), "no constraint 2")
        #expect(!Run.violates(small, prefix: [], constraint: -1), "no constraint −1")
        let cxSwap: Level = try F.cxSwap()
        #expect(Run.firstViolation(cxSwap, prefix: []) == nil, "the certified flag is not a constraint")
        #expect(Run.firstViolation(cxSwap, prefix: [0, 0]) == 0)
        let cxAfter: Level = try F.cxAfter()
        #expect(Run.firstViolation(cxAfter, prefix: [0, 1]) == nil)
        #expect(Run.firstViolation(cxAfter, prefix: [0, 1, 1, 0]) == nil, "counterexample 3 synchronized")
        #expect(Run.firstViolation(cxAfter, prefix: [0, 0, 0, 0]) == 1)
        let locked: Level = try F.locked()
        #expect(Run.firstViolation(locked, prefix: []) == nil, "the locked pendulum alone")
        #expect(Run.firstViolation(locked, prefix: [0, 0, 0]) == 1, "p0 unheld with the locked p1")
    }

    // MARK: Moves

    @Test func movesAtTheFixtureStart() throws {
        let small: Level = try F.fxSmall()
        let start: TimeglassSchedule = small.startSchedule
        let moves: [TimeglassToggle] = Run.moves(small, start)
        var expected: [TimeglassToggle] = []
        for k in 0..<3 {
            for slot in 0..<4 { expected.append(TimeglassToggle(pendulum: k, slot: slot)) }
        }
        #expect(moves == expected, "p0 s0 … s3, p1 s0 … s3, p2 s0 … s3")
        #expect(moves.count == 12)
        let locked: Level = try F.locked()
        let lockedMoves: [TimeglassToggle] = Run.moves(locked, locked.startSchedule)
        var lockedExpected: [TimeglassToggle] = []
        for k in [0, 2] {
            for slot in 0..<3 { lockedExpected.append(TimeglassToggle(pendulum: k, slot: slot)) }
        }
        #expect(lockedMoves == lockedExpected, "the locked pendulum 1 has no toggle")
        #expect(Run.applied(small, start, TimeglassToggle(pendulum: 3, slot: 0)) == nil, "pendulum 3")
        #expect(Run.applied(small, start, TimeglassToggle(pendulum: -1, slot: 0)) == nil, "pendulum −1")
        #expect(Run.applied(small, start, TimeglassToggle(pendulum: 0, slot: 4)) == nil, "slot 4")
        #expect(Run.applied(small, start, TimeglassToggle(pendulum: 0, slot: -1)) == nil, "slot −1")
        #expect(Run.applied(locked, locked.startSchedule, TimeglassToggle(pendulum: 1, slot: 0)) == nil, "locked")
        let one: TimeglassSchedule? = Run.applied(small, start, TimeglassToggle(pendulum: 2, slot: 2))
        #expect(one == F.schedule([[], [], [2], []]), "p2 held in slot 2")
        guard let first = one else { return }
        let two: TimeglassSchedule? = Run.applied(small, first, TimeglassToggle(pendulum: 1, slot: 2))
        #expect(two == F.schedule([[], [], [1, 2], []]), "slot lists stay sorted")
        guard let second = two else { return }
        let three: TimeglassSchedule? = Run.applied(small, second, TimeglassToggle(pendulum: 2, slot: 2))
        #expect(three == F.schedule([[], [], [1], []]), "a second toggle removes the hold")
        let back: TimeglassSchedule? = Run.applied(small, first, TimeglassToggle(pendulum: 2, slot: 2))
        #expect(back == start, "toggling twice restores the schedule")
    }

    @Test func movesAndAppliedEqualThePlainRuleOnEveryReachableSchedule() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxSwap(), try F.cxAfter(), try F.locked()]
        for level in levels {
            let reached: [TimeglassSchedule] = F.plainReachable(level, limit: 4_096) ?? []
            #expect(!reached.isEmpty, "\(level.id) is walked")
            let plain: [(pendulum: Int, slot: Int)] = F.plainToggles(level)
            var different: Int = 0
            for schedule in reached {
                let moves: [TimeglassToggle] = Run.moves(level, schedule)
                if moves.count != plain.count {
                    different += 1
                    continue
                }
                for index in 0..<plain.count {
                    let toggle: TimeglassToggle = moves[index]
                    if toggle.pendulum != plain[index].pendulum || toggle.slot != plain[index].slot { different += 1 }
                    let next: TimeglassSchedule = F.plainToggled(schedule, pendulum: toggle.pendulum,
                                                                 slot: toggle.slot)
                    if Run.applied(level, schedule, toggle) != next { different += 1 }
                }
            }
            #expect(different == 0, "\(level.id): moves and applied equal the plain toggles")
        }
    }

    // MARK: Malformed schedules (contract §Malformed schedules)

    @Test func malformedSchedulesNeverTrap() throws {
        let small: Level = try F.fxSmall()
        let start: TimeglassSchedule = small.startSchedule
        let empty: TimeglassSchedule = F.schedule([])
        #expect(Run.positions(small, empty) == Run.positions(small, start), "no slots read as empty slots")
        #expect(Run.readout(small, empty) == Run.readout(small, start))
        #expect(Run.judge(small, empty) == Run.judge(small, start))
        #expect(Run.readoutHash(small, empty) == Run.readoutHash(small, start), "the hash reads the normalized holds")
        #expect(Run.describe(small, empty, pendulum: 2) == Run.describe(small, start, pendulum: 2))
        let short: TimeglassSchedule = F.schedule([[], [], [2]])
        let padded: TimeglassSchedule = F.schedule([[], [], [2], []])
        #expect(Run.positions(small, short) == Run.positions(small, padded), "a short schedule pads with empty slots")
        #expect(Run.readout(small, short) == Run.readout(small, padded))
        #expect(Run.readoutHash(small, short) == Run.readoutHash(small, padded))
        var nineSlots: [[Int]] = [[], [], [2], [1, 2]]
        for _ in 0..<5 { nineSlots.append([0, 1, 2]) }
        let nine: TimeglassSchedule = F.schedule(nineSlots)
        #expect(nine.holds.count == 9)
        #expect(Run.judge(small, nine) == .synced(tick: 11), "extra slots are ignored")
        #expect(Run.readoutHash(small, nine) == Run.readoutHash(small, F.fxSolution))
        let stray: TimeglassSchedule = F.schedule([[-1], [7], [-1, 2, 7], [1, 2]])
        #expect(Run.positions(small, stray) == Run.positions(small, F.fxSolution), "pendulums −1 and 7 are ignored")
        #expect(Run.judge(small, stray) == .synced(tick: 11))
        #expect(Run.readoutHash(small, stray) == Run.readoutHash(small, F.fxSolution))
        let unsorted: TimeglassSchedule = F.schedule([[], [], [2, 2], [2, 1]])
        #expect(Run.readoutHash(small, unsorted) == Run.readoutHash(small, F.fxSolution), "sorted and distinct")
        let odd: [TimeglassSchedule] = [empty, short, nine, stray, unsorted,
                                        F.schedule([[Int.max], [Int.min], [], [], [], [], [], [], []])]
        for schedule in odd {
            #expect(Run.positions(small, schedule).count == 17)
            #expect(Run.readout(small, schedule).ticks.count == 17)
            #expect(Run.readoutHash(small, schedule).count == 64)
            #expect(Run.physicalJudge(small, schedule) != .impossible)
            #expect(!Run.describe(small, schedule, pendulum: 0).isEmpty)
            #expect(!Run.describe(small, schedule, tick: 16).isEmpty)
            #expect(Self.mismatches(small, schedule) == 0, "\(schedule.line) equals the plain run")
        }
        #expect(Run.moves(small, empty).isEmpty && Run.moves(small, nine).isEmpty, "no moves from malformed schedules")
        #expect(Run.applied(small, short, TimeglassToggle(pendulum: 0, slot: 3)) == nil, "a malformed schedule refuses")
    }

    // MARK: Hashes

    /// The readout text of the fixture's start, from the independent model.
    static let startText: String = "line 11 loop 4 horizon 16 window 8,16\n"
        + "pendulums 0:7,2,0,1m8;1:5,1,0,-1m4;2:9,1,-1,1m10\n"
        + "holds -|-|-|-\n"
        + "ticks 7,5,8;8,4,9;9,5,10;8,6,9;7,5,8;6,4,9;5,5,10;6,6,9;7,5,8;8,4,9;9,5,10;8,6,9;7,5,8;6,4,9;5,5,10;"
        + "6,6,9;7,5,8\n"
        + "judgement contact:6:0,1\n"

    /// The readout text of the fixture's solution, from the independent model.
    static let solutionText: String = "line 11 loop 4 horizon 16 window 8,16\n"
        + "pendulums 0:7,2,0,1m8;1:5,1,0,-1m4;2:9,1,-1,1m10\n"
        + "holds -|-|2|1,2\n"
        + "ticks 7,5,8;8,4,9;9,5,10;8,6,10;7,6,10;6,5,9;5,4,8;6,5,8;7,5,8;8,6,9;9,5,10;8,4,10;7,4,10;6,5,9;5,6,8;"
        + "6,5,8;7,5,8\n"
        + "judgement synced:11\n"

    @Test func readoutHashIsPinnedAndHashesTheReadout() throws {
        let small: Level = try F.fxSmall()
        #expect(Self.plainReadoutText(small, small.startSchedule) == Self.startText)
        #expect(Self.plainReadoutText(small, F.fxSolution) == Self.solutionText)
        let start: String = Run.readoutHash(small, small.startSchedule)
        let solution: String = Run.readoutHash(small, F.fxSolution)
        #expect(start == StableHash.sha256Hex(Array(Self.startText.utf8)), "the hash of the independent start text")
        #expect(solution == StableHash.sha256Hex(Array(Self.solutionText.utf8)), "the hash of the solution text")
        #expect(start.count == 64 && solution.count == 64 && start != solution)
        for level in try F.fixtures() {
            let plain: String = Self.plainReadoutText(level, level.startSchedule)
            #expect(Run.readoutHash(level, level.startSchedule) == StableHash.sha256Hex(Array(plain.utf8)),
                    "\(level.id) start readout")
        }
        let cxSwap: Level = try F.cxSwap()
        let swapText: String = Self.plainReadoutText(cxSwap, cxSwap.startSchedule)
        #expect(swapText.hasSuffix("\njudgement contact:3:0,1\n"), "the readout hash uses the physical judgement")
        let locked: Level = try F.locked()
        let lockedText: String = Self.plainReadoutText(locked, locked.startSchedule)
        #expect(lockedText.contains(";1:6,1,1,-1m5l;") && lockedText.contains("\nholds 1|-|-\n"), "locked marked l")
        F.checkPin("readout r03-g19-fx-small start", start, Self.pinnedStartReadout)
        F.checkPin("readout r03-g19-fx-small solution", solution, Self.pinnedSolutionReadout)
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableSchedule() throws {
        let small: Level = try F.fxSmall()
        let walk: (text: String, states: Int)? = Self.plainDigestText(small, limit: 4_096)
        #expect(walk?.states == 4_096, "4,096 reachable schedules")
        let text: String = walk?.text ?? ""
        let firstLines: String = "-|-|-|- contact:6:0,1\n" + "0|-|-|- contact:3:0,2\n" + "-|0|-|- contact:3:0,2\n"
        #expect(text.hasPrefix(firstLines), "the first three lines")
        #expect(text.contains("\n-|-|2|1,2 synced:11\n"), "the solution is reached")
        let digest: String? = Run.judgementDigest(small)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        F.checkPin("digest r03-g19-fx-small", digest ?? "nil", Self.pinnedSmallDigest)

        let cxSwap: Level = try F.cxSwap()
        let swapWalk: (text: String, states: Int)? = Self.plainDigestText(cxSwap, limit: 4_096)
        #expect(swapWalk?.states == 16, "16 reachable schedules")
        let swapText: String = swapWalk?.text ?? ""
        #expect(swapText.hasPrefix("-|- impossible\n0|- impossible\n-|0 impossible\n"), "the certified verdict")
        let swapDigest: String? = Run.judgementDigest(cxSwap)
        #expect(swapDigest == StableHash.sha256Hex(Array(swapText.utf8)))
        F.checkPin("digest r03-g19-cx-swap", swapDigest ?? "nil", Self.pinnedSwapDigest)

        let cxAfter: Level = try F.cxAfter()
        let afterWalk: (text: String, states: Int)? = Self.plainDigestText(cxAfter, limit: 4_096)
        #expect(afterWalk?.states == 16, "16 reachable schedules")
        let afterText: String = afterWalk?.text ?? ""
        #expect(afterText.hasPrefix("-|- unsynced\n0|- contact:1:0,1\n-|0 contact:2:0,1\n"))
        #expect(afterText.contains("\n1|0 synced:3\n"), "the solution is reached")
        let afterDigest: String? = Run.judgementDigest(cxAfter)
        #expect(afterDigest == StableHash.sha256Hex(Array(afterText.utf8)))
        F.checkPin("digest r03-g19-cx-after", afterDigest ?? "nil", Self.pinnedAfterDigest)

        #expect(Run.judgementDigest(try F.quad()) == nil, "quad: 2^16 schedules")
        #expect(Run.judgementDigest(try F.wide()) == nil, "wide: 2^24 schedules")
        let others: [Level] = [try F.cxRepeat(), try F.solo(), try F.pair(), try F.locked(), try F.tight()]
        let reachable: [Int] = [4, 8, 16, 64, 16]
        for index in 0..<others.count {
            let level: Level = others[index]
            let plain: (text: String, states: Int)? = Self.plainDigestText(level, limit: 4_096)
            #expect(plain?.states == reachable[index], "\(level.id) reachable schedules")
            var expected: String? = nil
            if let plainText = plain?.text { expected = StableHash.sha256Hex(Array(plainText.utf8)) }
            #expect(Run.judgementDigest(level) == expected, "\(level.id) digest")
        }
    }

    // MARK: Descriptions

    @Test func descriptionsNamePositionsMarksHoldsAndContacts() throws {
        let small: Level = try F.fxSmall()
        let start: TimeglassSchedule = small.startSchedule
        let solution: TimeglassSchedule = F.fxSolution
        let tick0: String = "tick 0: p0 at 7 (mark 8); p1 at 5 (mark 4); p2 at 8 (mark 10); no contact"
        #expect(Run.describe(small, start, tick: 0) == tick0)
        let tick6: String = "tick 6: p0 at 5 (mark 8); p1 at 5 (mark 4); p2 at 10 (mark 10), on mark; "
            + "contact: p0 and p1 share position 5"
        #expect(Run.describe(small, start, tick: 6) == tick6)
        let tick11: String = "tick 11: p0 at 8 (mark 8), on mark; p1 at 4 (mark 4), on mark; "
            + "p2 at 10 (mark 10), held, on mark; no contact"
        #expect(Run.describe(small, solution, tick: 11) == tick11)
        let tick14: String = "tick 14: p0 at 5 (mark 8); p1 at 6 (mark 4); p2 at 8 (mark 10); "
            + "contact: p0 and p1 swap places between ticks 13 and 14"
        #expect(Run.describe(small, solution, tick: 14) == tick14)
        let p2: String = "pendulum p2: pivot 9, amplitude 1, mark 10, free; held in slots 2, 3"
        #expect(Run.describe(small, solution, pendulum: 2) == p2)
        let p0: String = "pendulum p0: pivot 7, amplitude 2, mark 8, free; held in no slot"
        #expect(Run.describe(small, solution, pendulum: 0) == p0)
        let locked: Level = try F.locked()
        let p1: String = "pendulum p1: pivot 6, amplitude 1, mark 5, locked; held in slots 0"
        #expect(Run.describe(locked, locked.startSchedule, pendulum: 1) == p1)
        #expect(Run.describe(small, start, pendulum: 3) == "" && Run.describe(small, start, pendulum: -1) == "")
        #expect(Run.describe(small, start, tick: 17) == "" && Run.describe(small, start, tick: -1) == "")
        let colours: [String] = ["red", "green", "blue", "yellow", "orange", "purple", "cyan", "magenta", "white",
                                 "black", "gold", "silver"]
        for level in try F.fixtures() {
            let schedule: TimeglassSchedule = level.startSchedule
            var texts: [String] = []
            for k in 0..<level.pendulumCount {
                let text: String = Run.describe(level, schedule, pendulum: k)
                #expect(text.hasPrefix("pendulum p\(k): pivot ") && text.contains("mark "), "\(level.id) p\(k)")
                texts.append(text)
            }
            for tick in 0...level.horizon {
                let text: String = Run.describe(level, schedule, tick: tick)
                #expect(text.hasPrefix("tick \(tick): p0 at "), "\(level.id) tick \(tick)")
                texts.append(text)
            }
            for text in texts {
                // Whole words only: a colour word inside a longer word does not count.
                let found: [String] = Self.words(text)
                for colour in colours { #expect(!found.contains(colour), "\(level.id): no colour word") }
            }
        }
    }
}
