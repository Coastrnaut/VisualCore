// TimeLockLabyrinthRunTests — feature R03-G20-01 T-R03G2001-006 (FR-R03G2001-004 … 007, 010, 011; SC-R03G2001-004,
// 008; spec decisions 2 … 5 and 8; research S2 … S4, S7). The gate ids; every tick's route index, cells, wait flag
// and first contact and the judgement against the independent evaluation of `LabyrinthFixtures` (its own route walk
// with `t % loop`, literal end reversal of the sentinels and a pairwise scan) on every pattern set of the fixture and
// the three counterexamples and on 200 pattern sets of r03-g20-wide; the named judgements; the prefix-sound
// constraint form (equal to a brute-force check written in this file on every prefix); the moves and their
// application; malformed patterns; the readout hash; the judgement digest and the descriptions.
//
// Predictions of the independent model (research S7 and a second model of the run, outside the repository,
// 2026-12-23):
// - r03-g20-fx-small: the start run keeps the traveler on cell 6 (stranded); the nearest solution 0001|1000|0010 reads
//   escaped:15 (waits on ticks 1 … 3, 6 … 8 and 10); every slot open arrives at tick 8 and reads caught:10:1; 4,096
//   pattern sets, 4 escaping; the constraint form agrees with the brute-force check on all 8,191 prefixes.
// - r03-g20-cx-swap: the start swaps the traveler and the sentinel between ticks 2 and 3 (2, 3 then 3, 2),
//   caught:3:0. r03-g20-cx-hold: 10 caught:4:0, 01 caught:6:0. r03-g20-cx-after: 001 escaped:7, the sentinel on the
//   exit (17) at tick 10. r03-g20-locked: 4 escaping pattern sets of its six variables.
// - The readout hashes of the fixture's start 2e3e3eb2…afe0fd108 and solution 42dd9492…e526432d4f and the judgement
//   digests of r03-g20-fx-small 075b3e26…1783b37c39 (4,096 pattern sets), r03-g20-cx-swap fed09b13…c2ad9e80b
//   (4) and r03-g20-cx-after e3603199…f827a6a08 (8); the texts written in this file hash to exactly these values in
//   the model. r03-g20-wide has no digest (2⁴⁸ pattern sets).
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed hash and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import TimeLockLabyrinthCore

@Suite struct TimeLockLabyrinthRunTests {
    typealias Level = TimeLockLabyrinthLevel
    typealias Run = TimeLockLabyrinthRun
    typealias F = LabyrinthFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g20-fx-small start. "RECORD" until the lead pins the value printed by two
    /// agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedStartReadout: String =
        "2e3e3eb24dcfdb906e7f4568eb764300db4c255c87bb68d4066f684afe0fd108"

    /// The pinned readout hash of the r03-g20-fx-small nearest solution. "RECORD" likewise.
    static let pinnedSolutionReadout: String =
        "42dd94923820b759f458c17afa39a480694ff586c8672e376e1e25a526432d4f"

    /// The pinned judgement digest of r03-g20-fx-small (4,096 reachable pattern sets). "RECORD" likewise.
    static let pinnedSmallDigest: String =
        "075b3e261ff45a4e683032999cca947e38373603022213a684c9dd1783b37c39"

    /// The pinned judgement digest of r03-g20-cx-swap (4 reachable pattern sets). "RECORD" likewise.
    static let pinnedSwapDigest: String =
        "fed09b13e5466b6ac66b80857011842c1c01062c125235f184a941c17ad9e80b"

    /// The pinned judgement digest of r03-g20-cx-after (8 reachable pattern sets). "RECORD" likewise.
    static let pinnedAfterDigest: String =
        "e360319992d0f0a71a93a90dc5c14ad3c435730990b3cd9c06dae39f827a6a08"

    // MARK: Independent helpers

    /// The fixture's nearest solution: gate 0 open in slot 3, gate 1 in slot 0, gate 2 in slot 2.
    static let solutionLine: String = "0001|1000|0010"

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

    /// The kernel's `steps` row for a plain row: the route index, then the sentinel cells (the plain row also holds
    /// the traveler's cell in position 1; contract §Run: `steps` rows are route index, then sentinel cells).
    static func kernelRow(_ plain: [Int]) -> [Int] {
        guard plain.count >= 2 else { return plain }
        var row: [Int] = [plain[0]]
        for index in 2..<plain.count { row.append(plain[index]) }
        return row
    }

    /// The bodies' cells of a plain row: the traveler, then every sentinel.
    static func cells(_ plain: [Int]) -> [Int] {
        Array(plain.dropFirst())
    }

    /// The first contact at `tick` of a plain run, scanned pair by pair (traveler first): a shared cell before a swap
    /// for each pair, written here without `BodyContact.first`.
    static func plainContact(_ rows: [[Int]], tick: Int) -> BodyContact? {
        let now: [Int] = Self.cells(rows[tick])
        var before: [Int]? = nil
        if tick > 0 { before = Self.cells(rows[tick - 1]) }
        for i in 0..<now.count {
            for j in (i + 1)..<now.count {
                if now[i] == now[j] { return BodyContact(first: i, second: j, swapped: false) }
                if let previous = before, previous[i] == now[j], previous[j] == now[i] {
                    return BodyContact(first: i, second: j, swapped: true)
                }
            }
        }
        return nil
    }

    /// The number of differences between the kernel and the independent evaluation at `patterns`: the steps, every
    /// tick's route index, cells, wait flag and first contact, the readout's judgement, `physicalJudge` and `judge`.
    static func mismatches(_ level: Level, _ patterns: LabyrinthPatterns) -> Int {
        var count: Int = 0
        let rows: [[Int]] = F.plainSteps(level, patterns)
        let waited: [Bool] = F.plainWaited(level, patterns)
        if rows.count != level.horizon + 1 || waited.count != level.horizon + 1 { return 1 }
        var expectedSteps: [[Int]] = []
        for row in rows { expectedSteps.append(Self.kernelRow(row)) }
        if Run.steps(level, patterns) != expectedSteps { count += 1 }
        let shown: LabyrinthReadout = Run.readout(level, patterns)
        if shown.ticks.count != level.horizon + 1 { return count + 1 }
        for tick in 0..<shown.ticks.count {
            let entry: LabyrinthTick = shown.ticks[tick]
            if entry.tick != tick || entry.routeIndex != rows[tick][0] { count += 1 }
            if entry.cells != Self.cells(rows[tick]) || entry.waited != waited[tick] { count += 1 }
            if entry.contact != Self.plainContact(rows, tick: tick) { count += 1 }
        }
        let text: String = F.plainJudge(level, patterns)
        if shown.judgement.canonicalText != text { count += 1 }
        if Run.physicalJudge(level, patterns).canonicalText != text { count += 1 }
        if Run.judge(level, patterns).canonicalText != F.plainVerdict(level, patterns) { count += 1 }
        return count
    }

    /// The free gates of `level` written here: every gate index not in `locked`, in order.
    static func plainFree(_ level: Level) -> [Int] {
        var free: [Int] = []
        for gate in 0..<level.gateIndices.count where !level.locked.contains(gate) { free.append(gate) }
        return free
    }

    /// The brute-force constraint flags [constraint 0, constraint 1] of `prefix`, written from contract §Constraint
    /// form: decided gates are the locked ones and every free gate whose `loop` values are all present and 0 or 1;
    /// the run of a completion (undecided slots closed) is followed to the first tick t* at which the traveler stands
    /// at i with an undecided gate on i + 1; a contact at a tick ≤ t* violates 1, else
    /// t* + (last − i) + hold > horizon violates 0. Without such a tick the run is the same in every completion and
    /// its judgement decides: `caught` violates 1, `stranded` violates 0, `escaped` nothing.
    static func bruteFlags(_ level: Level, prefix: [Int]) -> [Bool] {
        let free: [Int] = Self.plainFree(level)
        let loop: Int = level.loop
        var values: [Int] = Array(repeating: 0, count: free.count * loop)
        var decided: Set<Int> = Set(level.locked)
        for position in 0..<free.count {
            var complete: Bool = true
            for slot in 0..<loop {
                let index: Int = position * loop + slot
                if index < prefix.count && (prefix[index] == 0 || prefix[index] == 1) {
                    values[index] = prefix[index]
                } else {
                    complete = false
                }
            }
            if complete { decided.insert(free[position]) }
        }
        let patterns: LabyrinthPatterns = F.plainPatterns(level, values: values)
        let rows: [[Int]] = F.plainSteps(level, patterns)
        let last: Int = level.route.count - 1
        var stop: Int? = nil
        for tick in 0..<rows.count {
            let index: Int = rows[tick][0]
            guard index < last, let gate = level.gateIndices.firstIndex(of: index + 1) else { continue }
            if !decided.contains(gate) {
                stop = tick
                break
            }
        }
        guard let tStar = stop else {
            let text: String = F.plainJudge(level, patterns)
            return [text == "stranded", text.hasPrefix("caught:")]
        }
        for tick in 0...tStar where Self.plainContact(rows, tick: tick) != nil { return [false, true] }
        let index: Int = rows[tStar][0]
        let late: Bool = tStar + (last - index) + level.hold > level.horizon
        return [late, false]
    }

    /// The first violated constraint of the brute-force flags, nil when none.
    static func bruteFirst(_ flags: [Bool]) -> Int? {
        for constraint in 0..<flags.count where flags[constraint] { return constraint }
        return nil
    }

    /// The readout text of the contract written independently: the header, the route, the gates, the sentinels, the
    /// plain patterns line, every tick's plain route index and cells and the plain judgement.
    static func plainReadoutText(_ level: Level, _ patterns: LabyrinthPatterns) -> String {
        var route: [String] = []
        for cell in level.route { route.append(String(cell)) }
        var gates: [String] = []
        for gate in 0..<level.gateIndices.count {
            var part: String = String(gate) + ":" + String(level.gateIndices[gate])
            if level.locked.contains(gate) { part += "l" }
            gates.append(part)
        }
        var sentinels: [String] = []
        for j in 0..<level.sentinelPivots.count {
            var part: String = String(j) + ":" + String(level.sentinelPivots[j]) + ","
            part += String(level.sentinelAxes[j]) + "," + String(level.sentinelAmplitudes[j]) + ","
            part += String(level.sentinelOffsets[j]) + "," + String(level.sentinelDirections[j])
            sentinels.append(part)
        }
        var ticks: [String] = []
        for row in F.plainSteps(level, patterns) {
            var values: [String] = []
            for value in Self.cells(row) { values.append(String(value)) }
            ticks.append(String(row[0]) + "@" + values.joined(separator: ","))
        }
        var text: String = "grid " + String(level.columns) + "x" + String(level.rows) + " loop " + String(level.loop)
        text += " hold " + String(level.hold) + " horizon " + String(level.horizon) + "\n"
        text += "route " + route.joined(separator: ",") + "\n"
        text += "gates " + gates.joined(separator: ";") + "\n"
        text += "sentinels " + sentinels.joined(separator: ";") + "\n"
        text += "patterns " + F.plainLine(patterns) + "\n"
        text += "ticks " + ticks.joined(separator: ";") + "\n"
        text += "judgement " + F.plainJudge(level, patterns) + "\n"
        return text
    }

    /// The digest text of the plain breadth-first walk ("<line> <verdict>" + LF per pattern set) and the count, or
    /// nil above `limit`.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, states: Int)? {
        guard let reached = F.plainReachable(level, limit: limit) else { return nil }
        var text: String = ""
        for patterns in reached { text += F.plainLine(patterns) + " " + F.plainVerdict(level, patterns) + "\n" }
        return (text, reached.count)
    }

    /// The whole words of `text` (split on every non-letter).
    static func words(_ text: String) -> [String] {
        text.split(whereSeparator: { !$0.isLetter }).map { String($0) }
    }

    /// The non-negative integers written in `text` (split on every non-digit).
    static func numbers(_ text: String) -> [Int] {
        var result: [Int] = []
        for part in text.split(whereSeparator: { !$0.isNumber }) {
            if let value = Int(part) { result.append(value) }
        }
        return result
    }

    /// True when `found` names `cell` either by its number or by its column and row.
    static func namesCell(_ found: [Int], _ cell: Int, columns: Int) -> Bool {
        if found.contains(cell) { return true }
        return found.contains(cell % columns) && found.contains(cell / columns)
    }

    // MARK: Gate ids

    @Test func gateIDsRoundTripAndRefuseNonCanonicalText() throws {
        let levels: [Level] = [try F.fxSmall(), try F.locked(), try F.wide()]
        for level in levels {
            var ids: Set<String> = []
            for k in 0..<level.gateCount {
                let expected: String = "g" + String(k)
                #expect(Run.gateID(level, gate: k) == expected, "\(level.id) gate \(k)")
                #expect(Run.gate(level, id: expected) == k, "\(level.id) \(expected) round-trips")
                ids.insert(expected)
            }
            #expect(ids.count == level.gateCount, "\(level.id): one id per gate")
            #expect(Run.gateID(level, gate: -1) == nil, "\(level.id) gate −1")
            #expect(Run.gateID(level, gate: level.gateCount) == nil, "\(level.id) past the gates")
        }
        let small: Level = levels[0]
        let accepted: [String] = ["g0", "g1", "g2"]
        for index in 0..<accepted.count { #expect(Run.gate(small, id: accepted[index]) == index) }
        let refused: [String] = ["g3", "g01", "g-1", "g+1", "G1", "g", "p1", "", " g1", "g1 ", "gg1", "g 1", "x"]
        for text in refused { #expect(Run.gate(small, id: text) == nil, "\(text) is refused") }
        let locked: Level = levels[1]
        #expect(Run.gate(locked, id: "g1") == 1, "a locked gate keeps its id")
        let wide: Level = levels[2]
        #expect(Run.gate(wide, id: "g5") == 5 && Run.gate(wide, id: "g6") == nil, "six gates")
    }

    // MARK: Runs

    @Test func everyPatternSetOfFourLevelsMatchesTheIndependentEvaluation() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxSwap(), try F.cxHold(), try F.cxAfter()]
        let expectedCounts: [Int] = [4_096, 4, 4, 8]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let every: [LabyrinthPatterns] = F.plainAllPatterns(level)
            #expect(every.count == expectedCounts[position], "\(level.id) pattern sets")
            #expect(Set(every).count == every.count, "\(level.id) pattern sets are distinct")
            var count: Int = 0
            for patterns in every { count += Self.mismatches(level, patterns) }
            #expect(count == 0, "\(level.id): steps, cells, waits, contacts and judgements equal the plain run")
        }
    }

    @Test func pseudoRandomPatternSetsOfTheWideLevelMatchTheIndependentEvaluation() throws {
        let wide: Level = try F.wide()
        #expect(wide.gateCount == 6 && wide.loop == 8, "48 slot bits")
        var generator: F.LCG = F.LCG(seed: 1)
        var count: Int = 0
        var distinct: Set<LabyrinthPatterns> = []
        for _ in 0..<200 {
            var gates: [[Int]] = []
            for _ in 0..<wide.gateCount {
                var slots: [Int] = []
                for _ in 0..<wide.loop { slots.append(generator.next(below: 2)) }
                gates.append(slots)
            }
            let patterns: LabyrinthPatterns = LabyrinthPatterns(gates: gates)
            distinct.insert(patterns)
            count += Self.mismatches(wide, patterns)
        }
        #expect(count == 0, "r03-g20-wide: 200 pattern sets from the LCG (seed 1)")
        #expect(distinct.count > 100, "the sequence varies")
        for level in try F.fixtures() {
            #expect(Self.mismatches(level, level.startPatterns) == 0, "\(level.id) start")
        }
    }

    @Test func theFixtureStartRunEqualsTheModel() throws {
        let small: Level = try F.fxSmall()
        let readout: LabyrinthReadout = Run.readout(small, small.startPatterns)
        #expect(readout.ticks.count == 18, "ticks 0 … 17")
        let expected: [[Int]] = [[6, 9, 17], [6, 15, 23], [6, 21, 29]]
        for tick in 0..<expected.count {
            #expect(readout.ticks[tick].cells == expected[tick], "tick \(tick)")
            #expect(readout.ticks[tick].routeIndex == 0, "the traveler stays at the entry at tick \(tick)")
        }
        let steps: [[Int]] = Run.steps(small, small.startPatterns)
        #expect(steps.count == 18)
        #expect(steps[0] == [0, 9, 17] && steps[1] == [0, 15, 23] && steps[2] == [0, 21, 29], "index, sentinels")
        for tick in 0..<readout.ticks.count {
            #expect(readout.ticks[tick].cells[0] == 6, "the traveler on cell 6 at tick \(tick)")
            #expect(readout.ticks[tick].contact == nil, "no contact at tick \(tick)")
        }
        #expect(readout.ticks[0].waited == false, "nothing waits before tick 0")
        #expect(readout.ticks[1].waited, "the traveler waits at the closed gate 0")
        #expect(readout.judgement == .stranded)
    }

    // MARK: Judgements

    @Test func namedJudgementsMatchTheIndependentEvaluation() throws {
        let small: Level = try F.fxSmall()
        let solution: LabyrinthPatterns = F.patterns(Self.solutionLine)
        #expect(solution.line == Self.solutionLine)
        #expect(Run.judge(small, solution) == .escaped(tick: 15))
        #expect(Run.judge(small, solution).canonicalText == "escaped:15")
        let solved: LabyrinthReadout = Run.readout(small, solution)
        let indices: [Int] = [0, 0, 0, 0, 1, 2, 2, 2, 2, 3, 3, 4, 5, 6, 7, 8, 8, 8]
        var shownIndices: [Int] = []
        for entry in solved.ticks { shownIndices.append(entry.routeIndex) }
        #expect(shownIndices == indices, "route index per tick")
        let waitTicks: Set<Int> = [1, 2, 3, 6, 7, 8, 10]
        for tick in 0..<solved.ticks.count {
            #expect(solved.ticks[tick].waited == waitTicks.contains(tick), "wait flag at tick \(tick)")
            #expect(solved.ticks[tick].contact == nil, "no contact at tick \(tick)")
        }
        #expect(solved.ticks[15].cells == [29, 3, 23], "the exit reached at tick 15")
        #expect(solved.ticks[17].cells == [29, 15, 23], "held to tick 17")

        let everyOpen: LabyrinthPatterns = F.patterns("1111|1111|1111")
        let open: LabyrinthReadout = Run.readout(small, everyOpen)
        #expect(open.ticks[7].routeIndex == 7 && open.ticks[8].routeIndex == 8, "arrival at tick 8")
        #expect(open.ticks[8].cells == [29, 9, 17])
        #expect(open.ticks[10].cells == [29, 21, 29], "sentinel 1 steps onto the exit during the hold")
        #expect(open.ticks[10].contact == BodyContact(first: 0, second: 2, swapped: false), "a shared cell")
        #expect(open.judgement == .caught(tick: 10, sentinel: 1))
        #expect(Run.judge(small, everyOpen).canonicalText == "caught:10:1")

        let start: LabyrinthReadout = Run.readout(small, small.startPatterns)
        #expect(start.judgement == .stranded && start.judgement.canonicalText == "stranded")

        let cxSwap: Level = try F.cxSwap()
        let swapRun: LabyrinthReadout = Run.readout(cxSwap, cxSwap.startPatterns)
        let swapCells: Bool = swapRun.ticks[2].cells == [2, 3] && swapRun.ticks[3].cells == [3, 2]
        #expect(swapCells, "traveler 2 → 3, sentinel 3 → 2")
        let swap: BodyContact = BodyContact(first: 0, second: 1, swapped: true)
        #expect(swapRun.ticks[3].contact == swap, "a swap without a shared cell")
        for tick in 0...2 { #expect(swapRun.ticks[tick].contact == nil, "no contact at tick \(tick)") }
        #expect(Run.physicalJudge(cxSwap, cxSwap.startPatterns) == .caught(tick: 3, sentinel: 0))
        #expect(swapRun.judgement == .caught(tick: 3, sentinel: 0), "the readout is physical")
        #expect(Run.judge(cxSwap, cxSwap.startPatterns) == .impossible, "the certified flag answers first")
        #expect(Run.judge(cxSwap, cxSwap.startPatterns).canonicalText == "impossible")

        let cxAfter: Level = try F.cxAfter()
        let afterSolution: LabyrinthPatterns = F.patterns("001")
        #expect(Run.judge(cxAfter, afterSolution) == .escaped(tick: 7))
        let afterRun: LabyrinthReadout = Run.readout(cxAfter, afterSolution)
        #expect(afterRun.ticks[7].cells == [17, 23] && afterRun.ticks[9].cells == [17, 23], "arrival 7, hold to 9")
        #expect(afterRun.ticks[10].cells == [17, 17], "the sentinel on the exit at tick 10, after the hold")
        #expect(afterRun.ticks[10].contact == BodyContact(first: 0, second: 1, swapped: false))
        #expect(afterRun.judgement == .escaped(tick: 7), "a contact after the hold does not count")
        #expect(Run.judge(cxAfter, cxAfter.startPatterns) == .stranded)

        let cxHold: Level = try F.cxHold()
        let early: LabyrinthPatterns = F.patterns("10")
        #expect(Run.physicalJudge(cxHold, early) == .caught(tick: 4, sentinel: 0), "caught when it reaches the exit")
        #expect(Run.readout(cxHold, early).ticks[4].cells == [9, 9])
        #expect(Run.physicalJudge(cxHold, F.patterns("01")) == .caught(tick: 6, sentinel: 0), "during the hold")
        #expect(Run.physicalJudge(cxHold, cxHold.startPatterns) == .stranded)
        #expect(Run.judge(cxHold, early) == .impossible, "certified")

        let locked: Level = try F.locked()
        #expect(Run.judge(locked, locked.startPatterns) == .stranded)

        let named: [(level: Level, patterns: LabyrinthPatterns)] = [
            (small, solution), (small, everyOpen), (small, small.startPatterns), (cxSwap, cxSwap.startPatterns),
            (cxAfter, afterSolution), (cxAfter, cxAfter.startPatterns), (cxHold, early), (cxHold, F.patterns("01")),
            (cxHold, cxHold.startPatterns), (locked, locked.startPatterns),
        ]
        #expect(named.count >= 8, "at least 8 fixed pattern sets (SC-R03G2001-004)")
        for entry in named {
            #expect(Self.mismatches(entry.level, entry.patterns) == 0, "\(entry.level.id) \(entry.patterns.line)")
        }
        let texts: [String] = [LabyrinthJudgement.escaped(tick: 15).canonicalText,
                               LabyrinthJudgement.caught(tick: 10, sentinel: 1).canonicalText,
                               LabyrinthJudgement.stranded.canonicalText, LabyrinthJudgement.impossible.canonicalText]
        #expect(texts == ["escaped:15", "caught:10:1", "stranded", "impossible"])
    }

    // MARK: Constraint form

    @Test func domainSizesAndPatternsFromValues() throws {
        let small: Level = try F.fxSmall()
        #expect(Run.constraintCount(small) == 2)
        #expect(Run.domainSizes(small) == Array(repeating: 2, count: 12), "twelve 2s")
        #expect(Run.domainSizes(try F.cxSwap()) == [2, 2])
        #expect(Run.domainSizes(try F.cxHold()) == [2, 2])
        #expect(Run.domainSizes(try F.cxAfter()) == [2, 2, 2])
        let locked: Level = try F.locked()
        #expect(Run.domainSizes(locked) == Array(repeating: 2, count: 6), "gate 1 omitted")
        let solutionValues: [Int] = [0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 1, 0]
        #expect(Run.patterns(small, values: solutionValues) == F.patterns(Self.solutionLine))
        #expect(Run.patterns(small, values: Array(repeating: 0, count: 12)) == small.startPatterns)
        #expect(Run.patterns(small, values: Array(repeating: 1, count: 12)) == F.patterns("1111|1111|1111"))
        #expect(Run.patterns(locked, values: Array(repeating: 0, count: 6)) == locked.startPatterns, "g1 as stored")
        #expect(Run.patterns(locked, values: [1, 0, 0, 0, 0, 1]) == F.patterns("100|011|001"))
        var wrong: [Int] = solutionValues
        wrong[3] = 2
        #expect(Run.patterns(small, values: wrong) == nil, "a value 2 is outside its domain")
        wrong[3] = -1
        #expect(Run.patterns(small, values: wrong) == nil, "a value −1 is outside its domain")
        #expect(Run.patterns(small, values: Array(solutionValues.dropLast())) == nil, "one value short")
        #expect(Run.patterns(small, values: solutionValues + [0]) == nil, "one value too many")
    }

    @Test func constraintFormEqualsTheBruteForceCheckOnEveryPrefix() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxSwap(), try F.cxHold(), try F.cxAfter(), try F.locked()]
        let expectedSolutions: [Int] = [4, 0, 0, 1, 4]
        let expectedPrefixes: [Int] = [8_191, 7, 7, 15, 127]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let sizes: [Int] = Run.domainSizes(level)
            var solutions: [[Int]] = []
            var prefixes: Int = 0
            var inexact: Int = 0
            var different: Int = 0
            var plainDifferent: Int = 0
            var unreported: Int = 0
            for cut in 0...sizes.count {
                for prefix in Self.vectors(cut) {
                    prefixes += 1
                    let first: Int? = Run.firstViolation(level, prefix: prefix)
                    let flags: [Bool] = Self.bruteFlags(level, prefix: prefix)
                    if first != Self.bruteFirst(flags) { different += 1 }
                    if first != F.plainFirstViolation(level, prefix: prefix) { plainDifferent += 1 }
                    for constraint in 0..<2 {
                        let violated: Bool = Run.violates(level, prefix: prefix, constraint: constraint)
                        if violated != flags[constraint] { different += 1 }
                    }
                    if let reported = first, !Run.violates(level, prefix: prefix, constraint: reported) {
                        unreported += 1
                    }
                    guard cut == sizes.count else { continue }
                    let patterns: LabyrinthPatterns = F.plainPatterns(level, values: prefix)
                    let escaped: Bool = F.plainJudge(level, patterns).hasPrefix("escaped:")
                    if escaped { solutions.append(prefix) }
                    if (first == nil) != escaped { inexact += 1 }
                    if Run.patterns(level, values: prefix) != patterns { different += 1 }
                }
            }
            #expect(prefixes == expectedPrefixes[position], "\(level.id) prefixes")
            #expect(solutions.count == expectedSolutions[position], "\(level.id) solutions")
            #expect(different == 0, "\(level.id): equal to the brute-force check written here")
            #expect(plainDifferent == 0, "\(level.id): equal to the fixtures' plain first violation")
            #expect(inexact == 0, "\(level.id): a full prefix is refuted exactly when it does not escape")
            #expect(unreported == 0, "\(level.id): violates is true for every reported constraint")
        }
    }

    @Test func noPrefixOfASolutionIsRefuted() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxAfter(), try F.locked(), try F.solo(), try F.pair(),
                               try F.trio(), try F.tight()]
        let expectedSolutions: [Int] = [4, 1, 4, 3, 5, 16, 2]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let sizes: [Int] = Run.domainSizes(level)
            var refuted: Int = 0
            var solving: Int = 0
            for values in Self.vectors(sizes.count) {
                let patterns: LabyrinthPatterns = F.plainPatterns(level, values: values)
                guard F.plainJudge(level, patterns).hasPrefix("escaped:") else { continue }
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
        #expect(Run.firstViolation(small, prefix: [0, 0, 0, 0]) == 0, "gate 0 never opens: stranded")
        #expect(Run.firstViolation(small, prefix: [1, 1, 1, 1]) == nil, "gate 0 always open")
        #expect(Run.firstViolation(small, prefix: [0, 0, 0, 1]) == nil, "gate 0 open in slot 3")
        #expect(Run.firstViolation(small, prefix: [0, 0, 0, 1, 0, 0, 0, 0]) == 0, "gate 1 never opens")
        #expect(Run.firstViolation(small, prefix: [0, 0, 0, 1, 1, 0, 0, 0]) == nil, "gate 1 open in slot 0")
        #expect(Run.firstViolation(small, prefix: [0, 0, 0, 1, 1, 1, 1, 1]) == 1, "gate 1 open at once: caught")
        let solution: [Int] = [0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 1, 0]
        #expect(Run.firstViolation(small, prefix: solution) == nil, "the nearest solution")
        #expect(Run.firstViolation(small, prefix: solution + [5]) == nil, "entries past the variables are ignored")
        #expect(Run.firstViolation(small, prefix: [0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0]) == 1, "gate 2 shut: caught")
        #expect(Run.firstViolation(small, prefix: [2, 0, 0, 0]) == nil, "2 leaves gate 0 undecided")
        #expect(Run.firstViolation(small, prefix: [0, 0, 0]) == nil, "three values leave gate 0 undecided")
        #expect(Run.violates(small, prefix: [0, 0, 0, 0], constraint: 0))
        #expect(!Run.violates(small, prefix: [0, 0, 0, 0], constraint: 1), "no contact on the stranded run")
        #expect(!Run.violates(small, prefix: [], constraint: 2), "no constraint 2")
        #expect(!Run.violates(small, prefix: [], constraint: -1), "no constraint −1")
        let cxSwap: Level = try F.cxSwap()
        #expect(Run.firstViolation(cxSwap, prefix: []) == 1, "the swap at tick 3 comes before the gate is consulted")
        #expect(Run.firstViolation(cxSwap, prefix: [0, 1]) == 1)
        let cxAfter: Level = try F.cxAfter()
        #expect(Run.firstViolation(cxAfter, prefix: [0, 0]) == nil)
        #expect(Run.firstViolation(cxAfter, prefix: [0, 0, 1]) == nil, "counterexample 3 escapes")
        #expect(Run.firstViolation(cxAfter, prefix: [0, 0, 0]) == 0, "stranded")
        #expect(Run.firstViolation(cxAfter, prefix: [1, 0, 0]) == 1, "caught")
        let locked: Level = try F.locked()
        #expect(Run.firstViolation(locked, prefix: []) == nil, "the locked gate alone")
        #expect(Run.firstViolation(locked, prefix: [0, 0, 0]) == 0, "gate 0 never opens")
        #expect(Run.firstViolation(locked, prefix: [1, 1, 1]) == 1, "gate 0 always open: caught at tick 3")
    }

    // MARK: Moves

    @Test func movesAtTheFixtureStart() throws {
        let small: Level = try F.fxSmall()
        let start: LabyrinthPatterns = small.startPatterns
        let moves: [LabyrinthToggle] = Run.moves(small, start)
        var expected: [LabyrinthToggle] = []
        for gate in 0..<3 {
            for slot in 0..<4 { expected.append(LabyrinthToggle(gate: gate, slot: slot)) }
        }
        #expect(moves == expected, "g0 s0 … s3, g1 s0 … s3, g2 s0 … s3")
        #expect(moves.count == 12)
        let locked: Level = try F.locked()
        let lockedMoves: [LabyrinthToggle] = Run.moves(locked, locked.startPatterns)
        var lockedExpected: [LabyrinthToggle] = []
        for gate in [0, 2] {
            for slot in 0..<3 { lockedExpected.append(LabyrinthToggle(gate: gate, slot: slot)) }
        }
        #expect(lockedMoves == lockedExpected, "the locked gate 1 has no toggle (6 toggles)")
        #expect(Run.applied(small, start, LabyrinthToggle(gate: 3, slot: 0)) == nil, "gate 3")
        #expect(Run.applied(small, start, LabyrinthToggle(gate: -1, slot: 0)) == nil, "gate −1")
        #expect(Run.applied(small, start, LabyrinthToggle(gate: 0, slot: 4)) == nil, "slot 4")
        #expect(Run.applied(small, start, LabyrinthToggle(gate: 0, slot: -1)) == nil, "slot −1")
        #expect(Run.applied(locked, locked.startPatterns, LabyrinthToggle(gate: 1, slot: 0)) == nil, "locked")
        let one: LabyrinthPatterns? = Run.applied(small, start, LabyrinthToggle(gate: 2, slot: 2))
        #expect(one == F.patterns("0000|0000|0010"), "g2 opened in slot 2")
        guard let first = one else { return }
        let two: LabyrinthPatterns? = Run.applied(small, first, LabyrinthToggle(gate: 0, slot: 3))
        #expect(two == F.patterns("0001|0000|0010"))
        guard let second = two else { return }
        let three: LabyrinthPatterns? = Run.applied(small, second, LabyrinthToggle(gate: 1, slot: 0))
        #expect(three == F.patterns(Self.solutionLine), "three edits reach the nearest solution")
        let closed: LabyrinthPatterns? = Run.applied(small, first, LabyrinthToggle(gate: 2, slot: 2))
        #expect(closed == start, "a second toggle closes the slot again")
    }

    @Test func movesAndAppliedEqualThePlainRuleOnEveryReachablePatternSet() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxSwap(), try F.cxAfter(), try F.locked()]
        for level in levels {
            let reached: [LabyrinthPatterns] = F.plainReachable(level, limit: 4_096) ?? []
            #expect(!reached.isEmpty, "\(level.id) is walked")
            let plain: [(gate: Int, slot: Int)] = F.plainToggles(level)
            var different: Int = 0
            for patterns in reached {
                let moves: [LabyrinthToggle] = Run.moves(level, patterns)
                if moves.count != plain.count {
                    different += 1
                    continue
                }
                for index in 0..<plain.count {
                    let toggle: LabyrinthToggle = moves[index]
                    if toggle.gate != plain[index].gate || toggle.slot != plain[index].slot { different += 1 }
                    let next: LabyrinthPatterns = F.plainToggled(patterns, gate: toggle.gate, slot: toggle.slot)
                    if Run.applied(level, patterns, toggle) != next { different += 1 }
                }
            }
            #expect(different == 0, "\(level.id): moves and applied equal the plain toggles")
        }
    }

    // MARK: Malformed patterns (contract §Malformed patterns)

    @Test func malformedPatternsNeverTrap() throws {
        let small: Level = try F.fxSmall()
        let start: LabyrinthPatterns = small.startPatterns
        let solution: LabyrinthPatterns = F.patterns(Self.solutionLine)
        let none: LabyrinthPatterns = LabyrinthPatterns(gates: [])
        let seven: LabyrinthPatterns = LabyrinthPatterns(gates: solution.gates + Array(repeating: [1, 1, 1, 1],
                                                                                         count: 4))
        let emptySlots: LabyrinthPatterns = LabyrinthPatterns(gates: [[0, 0, 0, 1], [1, 0, 0, 0], []])
        let nineSlots: LabyrinthPatterns = LabyrinthPatterns(gates: [[0, 0, 0, 1, 1, 1, 1, 1, 1],
                                                                    [1, 0, 0, 0, 1, 1, 1, 1, 1],
                                                                    [0, 0, 1, 0, 1, 1, 1, 1, 1]])
        let twos: LabyrinthPatterns = LabyrinthPatterns(gates: [[0, 0, 0, 2], [1, 0, 0, 0], [0, 0, 1, 0]])
        let oneGate: LabyrinthPatterns = LabyrinthPatterns(gates: [[0, 0, 0, 1]])
        let extremes: LabyrinthPatterns = LabyrinthPatterns(gates: [[Int.max, Int.min, -1, 1], [1], [0, 0, 1]])
        #expect(seven.gates.count == 7 && nineSlots.gates[0].count == 9)
        // Each malformed set and the well-formed set it reads as: a missing gate or slot is closed, extra gates and
        // slots are ignored, a value other than 1 is closed.
        let cases: [(odd: LabyrinthPatterns, normal: LabyrinthPatterns, label: String)] = [
            (none, start, "no gates"),
            (seven, solution, "seven gates"),
            (emptySlots, F.patterns("0001|1000|0000"), "slots of length 0"),
            (nineSlots, solution, "slots of length 9"),
            (twos, F.patterns("0000|1000|0010"), "a value 2"),
            (oneGate, F.patterns("0001|0000|0000"), "one gate"),
            (extremes, F.patterns("0001|1000|0010"), "extreme values, short slots"),
        ]
        for entry in cases {
            let odd: LabyrinthPatterns = entry.odd
            let normal: LabyrinthPatterns = entry.normal
            #expect(Run.steps(small, odd) == Run.steps(small, normal), "\(entry.label): steps")
            #expect(Run.readout(small, odd) == Run.readout(small, normal), "\(entry.label): readout")
            #expect(Run.judge(small, odd) == Run.judge(small, normal), "\(entry.label): judge")
            #expect(Run.physicalJudge(small, odd) == Run.physicalJudge(small, normal), "\(entry.label)")
            #expect(Run.readoutHash(small, odd).count == 64, "\(entry.label): a hash")
            for gate in 0..<3 { #expect(!Run.describe(small, odd, gate: gate).isEmpty, "\(entry.label) g\(gate)") }
            #expect(Run.describe(small, odd, gate: 3).isEmpty, "\(entry.label): no gate 3")
            #expect(!Run.describe(small, odd, tick: 17).isEmpty, "\(entry.label): tick 17")
            #expect(Run.describe(small, odd, tick: 18).isEmpty, "\(entry.label): no tick 18")
        }
        #expect(Run.judge(small, seven) == .escaped(tick: 15), "extra gates are ignored")
        #expect(Run.judge(small, nineSlots) == .escaped(tick: 15), "extra slots are ignored")
        #expect(Run.judge(small, emptySlots) != .escaped(tick: 15), "an empty gate 2 stays closed")
        #expect(Run.judge(small, none) == .stranded, "no gates: every gate closed")
        let pattern: LabyrinthPatterns = LabyrinthPatterns(gates: [[1, 0], [2, 1], [1]])
        #expect(pattern.isOpen(0, atTick: 0, loop: 2) && pattern.isOpen(0, atTick: 2, loop: 2), "slot 0 repeats")
        #expect(!pattern.isOpen(0, atTick: 1, loop: 2) && !pattern.isOpen(0, atTick: 3, loop: 2))
        #expect(!pattern.isOpen(1, atTick: 0, loop: 2), "a value 2 is closed")
        #expect(!pattern.isOpen(2, atTick: 1, loop: 2), "a missing slot is closed")
        #expect(!pattern.isOpen(3, atTick: 0, loop: 2) && !pattern.isOpen(-1, atTick: 0, loop: 2), "missing gates")
        #expect(!pattern.isOpen(0, atTick: 0, loop: 0), "loop < 1")
    }

    // MARK: Hashes

    /// The readout text of the fixture's start, from the independent model.
    static let startText: String = "grid 6x6 loop 4 hold 2 horizon 17\n"
        + "route 6,7,8,9,10,16,22,28,29\n"
        + "gates 0:1;1:3;2:4\n"
        + "sentinels 0:15,1,2,-1,1;1:23,1,1,-1,1\n"
        + "patterns 0000|0000|0000\n"
        + "ticks 0@6,9,17;0@6,15,23;0@6,21,29;0@6,27,23;0@6,21,17;0@6,15,23;0@6,9,29;0@6,3,23;0@6,9,17;"
        + "0@6,15,23;0@6,21,29;0@6,27,23;0@6,21,17;0@6,15,23;0@6,9,29;0@6,3,23;0@6,9,17;0@6,15,23\n"
        + "judgement stranded\n"

    /// The readout text of the fixture's nearest solution, from the independent model.
    static let solutionText: String = "grid 6x6 loop 4 hold 2 horizon 17\n"
        + "route 6,7,8,9,10,16,22,28,29\n"
        + "gates 0:1;1:3;2:4\n"
        + "sentinels 0:15,1,2,-1,1;1:23,1,1,-1,1\n"
        + "patterns 0001|1000|0010\n"
        + "ticks 0@6,9,17;0@6,15,23;0@6,21,29;0@6,27,23;1@7,21,17;2@8,15,23;2@8,9,29;2@8,3,23;2@8,9,17;"
        + "3@9,15,23;3@9,21,29;4@10,27,23;5@16,21,17;6@22,15,23;7@28,9,29;8@29,3,23;8@29,9,17;8@29,15,23\n"
        + "judgement escaped:15\n"

    @Test func readoutHashIsPinnedAndHashesTheReadout() throws {
        let small: Level = try F.fxSmall()
        let solution: LabyrinthPatterns = F.patterns(Self.solutionLine)
        #expect(Self.plainReadoutText(small, small.startPatterns) == Self.startText)
        #expect(Self.plainReadoutText(small, solution) == Self.solutionText)
        let start: String = Run.readoutHash(small, small.startPatterns)
        let solved: String = Run.readoutHash(small, solution)
        #expect(start == StableHash.sha256Hex(Array(Self.startText.utf8)), "the hash of the independent start text")
        #expect(solved == StableHash.sha256Hex(Array(Self.solutionText.utf8)), "the hash of the solution text")
        #expect(start.count == 64 && solved.count == 64 && start != solved)
        for level in try F.fixtures() {
            let plain: String = Self.plainReadoutText(level, level.startPatterns)
            #expect(Run.readoutHash(level, level.startPatterns) == StableHash.sha256Hex(Array(plain.utf8)),
                    "\(level.id) start readout")
        }
        let cxSwap: Level = try F.cxSwap()
        let swapText: String = Self.plainReadoutText(cxSwap, cxSwap.startPatterns)
        #expect(swapText.hasSuffix("\njudgement caught:3:0\n"), "the readout hash uses the physical judgement")
        let locked: Level = try F.locked()
        let lockedText: String = Self.plainReadoutText(locked, locked.startPatterns)
        #expect(lockedText.contains("\ngates 0:2;1:4l;2:6\n"), "a locked gate is marked l")
        #expect(lockedText.contains("\npatterns 000|011|000\n"), "the locked gate as stored")
        F.checkPin("readout r03-g20-fx-small start", start, Self.pinnedStartReadout)
        F.checkPin("readout r03-g20-fx-small solution", solved, Self.pinnedSolutionReadout)
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachablePatternSet() throws {
        let small: Level = try F.fxSmall()
        let walk: (text: String, states: Int)? = Self.plainDigestText(small, limit: 4_096)
        #expect(walk?.states == 4_096, "4,096 reachable pattern sets")
        let text: String = walk?.text ?? ""
        let firstLines: String = "0000|0000|0000 stranded\n" + "1000|0000|0000 stranded\n"
            + "0100|0000|0000 stranded\n"
        #expect(text.hasPrefix(firstLines), "the first three lines")
        #expect(text.contains("\n0001|1000|0010 escaped:15\n"), "the nearest solution is reached")
        let digest: String? = Run.judgementDigest(small)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        F.checkPin("digest r03-g20-fx-small", digest ?? "nil", Self.pinnedSmallDigest)

        let cxSwap: Level = try F.cxSwap()
        let swapWalk: (text: String, states: Int)? = Self.plainDigestText(cxSwap, limit: 4_096)
        #expect(swapWalk?.states == 4, "4 reachable pattern sets")
        let swapText: String = swapWalk?.text ?? ""
        #expect(swapText == "00 impossible\n10 impossible\n01 impossible\n11 impossible\n", "the certified verdict")
        let swapDigest: String? = Run.judgementDigest(cxSwap)
        #expect(swapDigest == StableHash.sha256Hex(Array(swapText.utf8)))
        F.checkPin("digest r03-g20-cx-swap", swapDigest ?? "nil", Self.pinnedSwapDigest)

        let cxAfter: Level = try F.cxAfter()
        let afterWalk: (text: String, states: Int)? = Self.plainDigestText(cxAfter, limit: 4_096)
        #expect(afterWalk?.states == 8, "8 reachable pattern sets")
        let afterText: String = afterWalk?.text ?? ""
        let afterExpected: String = "000 stranded\n100 caught:6:0\n010 caught:6:0\n001 escaped:7\n"
            + "110 caught:6:0\n101 caught:6:0\n011 caught:6:0\n111 caught:6:0\n"
        #expect(afterText == afterExpected, "the model's eight lines")
        let afterDigest: String? = Run.judgementDigest(cxAfter)
        #expect(afterDigest == StableHash.sha256Hex(Array(afterText.utf8)))
        F.checkPin("digest r03-g20-cx-after", afterDigest ?? "nil", Self.pinnedAfterDigest)

        #expect(Run.judgementDigest(try F.wide()) == nil, "wide: 2⁴⁸ pattern sets")
        let others: [Level] = [try F.cxHold(), try F.solo(), try F.pair(), try F.locked(), try F.trio(),
                               try F.tight()]
        let reachable: [Int] = [4, 8, 16, 64, 256, 4]
        for index in 0..<others.count {
            let level: Level = others[index]
            let plain: (text: String, states: Int)? = Self.plainDigestText(level, limit: 4_096)
            #expect(plain?.states == reachable[index], "\(level.id) reachable pattern sets")
            var expected: String? = nil
            if let plainText = plain?.text { expected = StableHash.sha256Hex(Array(plainText.utf8)) }
            #expect(Run.judgementDigest(level) == expected, "\(level.id) digest")
        }
    }

    // MARK: Descriptions

    @Test func descriptionsNameRouteIndicesCellsSlotsWaitsAndContacts() throws {
        let small: Level = try F.fxSmall()
        let start: LabyrinthPatterns = small.startPatterns
        let solution: LabyrinthPatterns = F.patterns(Self.solutionLine)
        // Gate 2 stands on route index 4, cell 10 = (4, 1), open in slot 2 of the solution.
        let gate2: String = Run.describe(small, solution, gate: 2)
        let gate2Numbers: [Int] = Self.numbers(gate2)
        #expect(gate2.contains("g2"), "\(gate2): the gate id")
        #expect(gate2Numbers.contains(4) && gate2Numbers.contains(1), "\(gate2): route index 4, column 4, row 1")
        #expect(gate2 != Run.describe(small, start, gate: 2), "the open slots are named")
        // Gate 0 stands on route index 1, cell 7 = (1, 1), open in slot 3.
        let gate0: String = Run.describe(small, solution, gate: 0)
        #expect(gate0.contains("g0") && Self.numbers(gate0).contains(3), "\(gate0): slot 3")
        let locked: Level = try F.locked()
        // Gate 1 of r03-g20-locked: route index 4, cell 20 = (4, 2), locked, open in slots 1 and 2.
        let lockedGate: String = Run.describe(locked, locked.startPatterns, gate: 1)
        let lockedNumbers: [Int] = Self.numbers(lockedGate)
        #expect(Self.words(lockedGate.lowercased()).contains("locked"), "\(lockedGate): locked")
        #expect(lockedNumbers.contains(4) && lockedNumbers.contains(2) && lockedNumbers.contains(1), "\(lockedGate)")
        #expect(Run.describe(small, start, gate: 3) == "" && Run.describe(small, start, gate: -1) == "")
        #expect(Run.describe(small, start, tick: 18) == "" && Run.describe(small, start, tick: -1) == "")

        // Tick 6 of the solution: route index 2, cell 8 = (2, 1), waited; sentinels on 9 and 29.
        let tick6: String = Run.describe(small, solution, tick: 6)
        let tick6Numbers: [Int] = Self.numbers(tick6)
        #expect(tick6Numbers.contains(6) && tick6Numbers.contains(2), "\(tick6): tick and route index")
        #expect(Self.namesCell(tick6Numbers, 8, columns: 6), "\(tick6): the traveler's cell")
        #expect(Self.namesCell(tick6Numbers, 9, columns: 6) && Self.namesCell(tick6Numbers, 29, columns: 6))
        #expect(tick6.lowercased().contains("wait"), "\(tick6): the wait is named")
        // Tick 10 with every slot open: the traveler on the exit 29 = (5, 4) and sentinel 1 on it.
        let contactTick: String = Run.describe(small, F.patterns("1111|1111|1111"), tick: 10)
        #expect(contactTick.lowercased().contains("contact"), "\(contactTick): the contact is named")
        #expect(Self.namesCell(Self.numbers(contactTick), 29, columns: 6), "\(contactTick): the exit")
        let cxSwap: Level = try F.cxSwap()
        let swapTick: String = Run.describe(cxSwap, cxSwap.startPatterns, tick: 3)
        #expect(swapTick.lowercased().contains("swap"), "\(swapTick): the swap is named")

        let colours: [String] = ["red", "green", "blue", "yellow", "orange", "purple", "cyan", "magenta", "white",
                                 "black", "gold", "silver", "amber", "violet", "pink", "grey", "gray"]
        for level in try F.fixtures() {
            var texts: [String] = []
            let sets: [LabyrinthPatterns] = [level.startPatterns,
                                             LabyrinthPatterns(gates: Array(repeating: Array(repeating: 1,
                                                                                             count: level.loop),
                                                                            count: level.gateCount))]
            for patterns in sets {
                let rows: [[Int]] = F.plainSteps(level, patterns)
                for k in 0..<level.gateCount {
                    let text: String = Run.describe(level, patterns, gate: k)
                    let found: [Int] = Self.numbers(text)
                    let index: Int = level.gateIndices[k]
                    #expect(found.contains(index), "\(level.id) g\(k): route index \(index)")
                    #expect(Self.namesCell(found, level.route[index], columns: level.columns), "\(level.id) g\(k)")
                    texts.append(text)
                }
                for tick in 0...level.horizon {
                    let text: String = Run.describe(level, patterns, tick: tick)
                    let found: [Int] = Self.numbers(text)
                    #expect(found.contains(tick) && found.contains(rows[tick][0]), "\(level.id) tick \(tick)")
                    var named: Bool = true
                    for cell in Self.cells(rows[tick]) where !Self.namesCell(found, cell, columns: level.columns) {
                        named = false
                    }
                    #expect(named, "\(level.id) tick \(tick): every body's cell")
                    texts.append(text)
                }
            }
            for text in texts {
                // Whole words only: a colour word inside a longer word ("anchored" contains "red") does not count.
                let found: [String] = Self.words(text.lowercased())
                for colour in colours { #expect(!found.contains(colour), "\(level.id): no colour word") }
            }
        }
    }
}
