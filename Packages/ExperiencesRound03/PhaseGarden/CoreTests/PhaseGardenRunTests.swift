// PhaseGardenRunTests — feature R03-G21-01 T-R03G2101-006 (FR-R03G2101-004 … 007, 010, 011; SC-R03G2101-004, 008;
// spec decisions 2 … 6 and 8; contract §Constraint form, §Malformed loops, §Texts). The slot and flower ids; every
// tick's phases, bloom set and lone counts and the judgement against the independent evaluation of
// `IndependentGarden` (its own `t % loop`, a literal fixed-point bloom closure) on every loop of the fixture, the
// three counterexamples, r03-g21-tight and r03-g21-locked and on 200 loops of r03-g21-wide; the named judgements;
// the prefix-sound constraint form (equal to a brute-force check written in this file on every prefix, and sound
// against every completion); the moves and their application; malformed loops; the readout hash; the judgement
// digest and the descriptions.
//
// Predictions of the independent model (research S7 and a second model of the run, outside the repository,
// 2026-12-23):
// - r03-g21-fx-small start 010101: phases (0,0,1) (1,1,2) (3,2,3) (4,3,4) (6,4,5) (7,5,6) at ticks 0 … 5; flower 0
//   blooms alone at tick 6 (lone 1,0,0), flower 2 at tick 8 (1,0,1): wilted:8:2. 020202: (7,10,8) at tick 7,
//   (0,0,0) at tick 8 with bloom list [0, 1, 2]: synced:8.
// - r03-g21-cx-cascade 22: tick 1 (4,0) bloom [1] lone (0,1); tick 2 (5,2); tick 3 (0,0) bloom [0, 1]: synced:3.
//   cx-wilt 00: wilted:1:1. cx-late 00: unsynced (late sync).
// - r03-g21-tight: 100 synced:4 (bloom list [1, 0] at tick 4: flower 1's pollen pushes flower 0); 000 unsynced; 112
//   unsynced (sync at 8); 222 syncs at 5 (bloom list [1, 0]) then wilted:8:1; 002 wilted:8:1 before any sync.
// - Prefixes and refuted prefixes of the constraint form (the contract's rule): fx-small 5,461 / 4,135, cx-cascade
//   13 / 8, cx-wilt 13 / 12, cx-late 13 / 9, tight 40 / 22, locked 85 / 63; solutions 68, 1, 0, 0, 5, 16; no prefix
//   of a solution refuted on those levels and on pair (2), trio (3) and quad (9).
// - Readout hashes: fx-small 010101 790d7c7bd9155716261786055abadc0422a1288e6d7fe50ab5f49ecaf00a6d0a, 020202
//   4630d7a12429fb287c5a5f999e27176b63e3907ca46e24dfd52dfb8702897398.
// - Judgement digests (reachable loops): fx-small f2d1ba1f…c5d8b9a775 (4,096), cx-cascade 147f6980…646e8c3ec87 (9),
//   cx-wilt and cx-late 54b99edf…34221e9a14b (9 each; the same nine "impossible" lines), pair 98db5d53…0151e05f9e1
//   (27), trio 0d600de4…f238c83bc98b5a (256), quad f094d22b…cc36f910f6cc5a (625), locked 214c6b4a…0aa5494c5f (64),
//   tight 37ed3c9f…3a44098aa0d3 (27). r03-g21-wide has no digest (390,625 loops).
//
// Pinning rule (tasks.md): a pinned value "RECORD" records an Issue through `checkPin`; the lead pins the value after
// two agreeing host runs, each compared with the prediction above. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhaseGardenCore

@Suite struct PhaseGardenRunTests {
    typealias Level = PhaseGardenLevel
    typealias Run = PhaseGardenRun
    typealias F = PhaseGardenFixtures
    typealias Plain = IndependentGarden

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g21-fx-small start (010101). "RECORD" until the lead pins the value printed
    /// by two agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedStartReadout: String =
        "790d7c7bd9155716261786055abadc0422a1288e6d7fe50ab5f49ecaf00a6d0a"

    /// The pinned readout hash of the r03-g21-fx-small nearest syncing loop (020202). "RECORD" likewise.
    static let pinnedSyncedReadout: String =
        "4630d7a12429fb287c5a5f999e27176b63e3907ca46e24dfd52dfb8702897398"

    /// The pinned judgement digests of every fixed level but r03-g21-wide, by level id. "RECORD" likewise.
    static let pinnedDigests: [String: String] = [
        "r03-g21-fx-small": "f2d1ba1f7bb3dc1f52f3d1883e7e9bdfdde269f4f10292376c5f47c5d8b9a775",
        "r03-g21-cx-cascade": "147f69807413499056af3096e335aec23cbb059e218243d64759e646e8c3ec87",
        "r03-g21-cx-wilt": "54b99edf1f802a85d319e513886473bebc0a5b7a5e98bc63651f634221e9a14b",
        "r03-g21-cx-late": "54b99edf1f802a85d319e513886473bebc0a5b7a5e98bc63651f634221e9a14b",
        "r03-g21-pair": "98db5d537c423a82b1dfef3370f4e0795ce08a2a4f5267cec3dfa0151e05f9e1",
        "r03-g21-trio": "0d600de46db75c30823c061c81b6b7ba1ffb006f31f3a86cc9f238c83bc98b5a",
        "r03-g21-quad": "f094d22b73d103aa8ef8898eb9070c54e1fd30870f159b1fedcc36f910f6cc5a",
        "r03-g21-locked": "214c6b4a61a57d98c9cf273b60319d05eae04c22687a5f2236ecda0aa5494c5f",
        "r03-g21-tight": "37ed3c9f2ccc19adb078d70d7f8a60eecba8c9efde9af4aaab393a44098aa0d3",
    ]

    // MARK: Independent helpers

    /// The digits of `line` as loop values ("020202" → [0, 2, 0, 2, 0, 2]).
    static func digits(_ line: String) -> [Int] {
        var values: [Int] = []
        for character in line {
            if let value = character.wholeNumberValue { values.append(value) }
        }
        return values
    }

    /// The gust loop written as `line`.
    static func loop(_ line: String) -> GustLoop {
        GustLoop(values: Self.digits(line))
    }

    /// The free slots of `level` written here: every slot 0 ..< loop not in `locked`, in order.
    static func plainFree(_ level: Level) -> [Int] {
        var free: [Int] = []
        for slot in 0..<level.loop where !level.locked.contains(slot) { free.append(slot) }
        return free
    }

    /// Every vector of length `count` over 0 ..< `base`, in lexicographic order (the last entry fastest); one empty
    /// vector for 0.
    static func vectors(_ count: Int, base: Int) -> [[Int]] {
        var result: [[Int]] = []
        var current: [Int] = Array(repeating: 0, count: count)
        while true {
            result.append(current)
            var position: Int = count - 1
            while position >= 0 && current[position] == base - 1 {
                current[position] = 0
                position -= 1
            }
            if position < 0 { return result }
            current[position] += 1
        }
    }

    /// The whole loop of `level` with the free slots set from `free` (missing entries calm), locked slots as stored.
    static func fullValues(_ level: Level, free values: [Int]) -> [Int] {
        let free: [Int] = Self.plainFree(level)
        var full: [Int] = level.gusts
        for position in 0..<free.count {
            full[free[position]] = position < values.count ? values[position] : 0
        }
        return full
    }

    /// The free-slot values of a whole loop.
    static func freeValues(_ level: Level, _ full: [Int]) -> [Int] {
        var values: [Int] = []
        for slot in Self.plainFree(level) { values.append(full[slot]) }
        return values
    }

    /// The judgement `judge` gives in the independent evaluation: "impossible" on a certified level, else physical.
    static func plainVerdict(_ level: Level, _ values: [Int]) -> String {
        if level.certifiedImpossible { return "impossible" }
        return Plain.run(level, values).judgement
    }

    /// The number of differences between the kernel and the independent evaluation at `values`: every tick's index,
    /// phases, bloom set (the kernel's list sorted, without repeats) and lone counts; `ticks` equal to the readout's
    /// ticks; the readout's judgement, `physicalJudge` and `judge`.
    static func mismatches(_ level: Level, _ values: [Int]) -> Int {
        var count: Int = 0
        let plain: (ticks: [Plain.Tick], judgement: String) = Plain.run(level, values)
        let gusts: GustLoop = GustLoop(values: values)
        let shown: BloomReadout = Run.readout(level, gusts)
        if plain.ticks.count != level.horizon + 1 { return 1 }
        if shown.ticks.count != level.horizon + 1 { return 1 }
        for tick in 0..<shown.ticks.count {
            let entry: BloomTick = shown.ticks[tick]
            let expected: Plain.Tick = plain.ticks[tick]
            if entry.tick != tick || entry.phases != expected.phases { count += 1 }
            if entry.bloomed.sorted() != expected.bloomedSet { count += 1 }
            if Set(entry.bloomed).count != entry.bloomed.count { count += 1 }
            if entry.lone != expected.lone { count += 1 }
        }
        if Run.ticks(level, gusts) != shown.ticks { count += 1 }
        if shown.judgement.canonicalText != plain.judgement { count += 1 }
        if Run.physicalJudge(level, gusts).canonicalText != plain.judgement { count += 1 }
        if Run.judge(level, gusts).canonicalText != Self.plainVerdict(level, values) { count += 1 }
        return count
    }

    /// True when a lone bloom at `tick` brings some flower's lone count above its stamina.
    static func wilts(_ level: Level, _ ticks: [Plain.Tick], _ tick: Int) -> Bool {
        for flower in 0..<level.flowerCount {
            let now: Int = ticks[tick].lone[flower]
            let before: Int = ticks[tick - 1].lone[flower]
            if now > level.stamina[flower] && now > before { return true }
        }
        return false
    }

    /// The brute-force constraint flags [constraint 0, constraint 1] of `prefix`, written from contract §Constraint
    /// form on the independent evaluation: the free slots past the prefix are undecided (calm in the completion run
    /// here); t* is the first tick 0 ..< horizon whose slot is undecided. Without one, the physical judgement decides
    /// (`unsynced` violates 0, `wilted` 1, `synced` nothing). Otherwise ticks 1 … t* are scanned: a sync too late for
    /// the hold violates 0, a wilt violates 1, a hold ended without a wilt violates nothing; with no sync by t*,
    /// t* + 1 + hold > horizon violates 0.
    static func bruteFlags(_ level: Level, prefix: [Int]) -> [Bool] {
        let free: [Int] = Self.plainFree(level)
        let values: [Int] = Self.fullValues(level, free: prefix)
        var undecided: Set<Int> = []
        if prefix.count < free.count {
            for position in prefix.count..<free.count { undecided.insert(free[position]) }
        }
        var stop: Int? = nil
        for tick in 0..<level.horizon where undecided.contains(tick % level.loop) {
            stop = tick
            break
        }
        let plain: (ticks: [Plain.Tick], judgement: String) = Plain.run(level, values)
        guard let tStar = stop else {
            return [plain.judgement == "unsynced", plain.judgement.hasPrefix("wilted:")]
        }
        var sync: Int? = nil
        if tStar >= 1 {
            for tick in 1...tStar {
                let all: Bool = plain.ticks[tick].bloomedSet.count == level.flowerCount
                if sync == nil && all {
                    sync = tick
                    if tick + level.hold > level.horizon { return [true, false] }
                } else if Self.wilts(level, plain.ticks, tick) {
                    return [false, true]
                }
                if let at = sync, tick == at + level.hold { return [false, false] }
            }
        }
        if sync == nil && tStar + 1 + level.hold > level.horizon { return [true, false] }
        return [false, false]
    }

    /// The first violated constraint of the brute-force flags, nil when none.
    static func bruteFirst(_ flags: [Bool]) -> Int? {
        for constraint in 0..<flags.count where flags[constraint] { return constraint }
        return nil
    }

    /// The moves written here: every free slot in order, each value 0 … n in order, the current value skipped.
    static func plainMoves(_ level: Level, _ values: [Int]) -> [(slot: Int, value: Int)] {
        var moves: [(slot: Int, value: Int)] = []
        for slot in Self.plainFree(level) {
            for value in 0...level.flowerCount where value != values[slot] { moves.append((slot, value)) }
        }
        return moves
    }

    /// The readout text of the contract written independently. The bloom list is the independent bloom set (sorted),
    /// which equals the cascade order on levels whose links all end on the last flower or that have two flowers
    /// linked 0 → 1 (fx-small and the three counterexamples).
    static func plainReadoutText(_ level: Level, _ values: [Int]) -> String {
        let plain: (ticks: [Plain.Tick], judgement: String) = Plain.run(level, values)
        var flowers: [String] = []
        for flower in 0..<level.periods.count {
            var part: String = String(flower) + ":" + String(level.periods[flower]) + ","
            part += String(level.phases[flower]) + "," + String(level.stamina[flower])
            flowers.append(part)
        }
        var links: [String] = []
        for link in 0..<level.linkFrom.count {
            let part: String = String(level.linkFrom[link]) + ">" + String(level.linkTo[link]) + "+"
            links.append(part + String(level.linkNudge[link]))
        }
        var ticks: [String] = []
        for tick in plain.ticks {
            let phases: String = tick.phases.map { String($0) }.joined(separator: ",")
            let blooms: String = tick.bloomedSet.map { String($0) }.joined(separator: ",")
            let lone: String = tick.lone.map { String($0) }.joined(separator: ",")
            ticks.append(phases + "/" + blooms + "/" + lone)
        }
        var text: String = "garden " + String(level.periods.count) + " loop " + String(level.loop)
        text += " hold " + String(level.hold) + " horizon " + String(level.horizon) + "\n"
        text += "flowers " + flowers.joined(separator: ";") + "\n"
        text += "links " + links.joined(separator: ";") + "\n"
        text += "gusts " + Plain.line(values) + "\n"
        text += "ticks " + ticks.joined(separator: ";") + "\n"
        text += "judgement " + plain.judgement + "\n"
        return text
    }

    /// The digest text of a plain breadth-first walk from the start ("<line> <verdict>" + LF per loop, successors the
    /// plain moves in order) and the count, or nil above `limit`.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, states: Int)? {
        let start: [Int] = level.gusts
        var seen: Set<[Int]> = [start]
        var queue: [[Int]] = [start]
        var head: Int = 0
        var text: String = ""
        while head < queue.count {
            let values: [Int] = queue[head]
            head += 1
            text += Plain.line(values) + " " + Self.plainVerdict(level, values) + "\n"
            for move in Self.plainMoves(level, values) {
                var next: [Int] = values
                next[move.slot] = move.value
                guard !seen.contains(next) else { continue }
                seen.insert(next)
                if seen.count > limit { return nil }
                queue.append(next)
            }
        }
        return (text, queue.count)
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

    // MARK: Ids

    @Test func slotIDsRoundTripAndRefuseNonCanonicalText() throws {
        let levels: [Level] = [try F.fxSmall(), try F.locked(), try F.wide()]
        for level in levels {
            var ids: Set<String> = []
            for slot in 0..<level.loop {
                let expected: String = "s" + String(slot)
                #expect(Run.slotID(level, slot: slot) == expected, "\(level.id) slot \(slot)")
                #expect(Run.slot(level, id: expected) == slot, "\(level.id) \(expected) round-trips")
                ids.insert(expected)
            }
            #expect(ids.count == level.loop, "\(level.id): one id per slot")
            #expect(Run.slotID(level, slot: -1) == nil, "\(level.id) slot −1")
            #expect(Run.slotID(level, slot: level.loop) == nil, "\(level.id) past the loop")
        }
        let small: Level = levels[0]
        let accepted: [String] = ["s0", "s1", "s2", "s3", "s4", "s5"]
        for index in 0..<accepted.count { #expect(Run.slot(small, id: accepted[index]) == index) }
        let refused: [String] = ["s6", "s01", "s-1", "s+1", "S1", "s", "x", "", " s1", "s1 ", "ss1", "s 1", "f1"]
        for text in refused { #expect(Run.slot(small, id: text) == nil, "\(text) is refused") }
        let locked: Level = levels[1]
        #expect(Run.slot(locked, id: "s1") == 1, "a locked slot keeps its id")
        #expect(Run.slot(locked, id: "s4") == 4 && Run.slot(locked, id: "s5") == nil, "five slots")
        let wide: Level = levels[2]
        #expect(Run.slot(wide, id: "s7") == 7 && Run.slot(wide, id: "s8") == nil, "eight slots")
    }

    @Test func flowerIDsRoundTripAndRefuseNonCanonicalText() throws {
        let small: Level = try F.fxSmall()
        #expect(Run.flowerID(small, value: 0) == "calm")
        #expect(Run.value(small, flowerID: "calm") == 0)
        for value in 1...3 {
            let expected: String = "f" + String(value - 1)
            #expect(Run.flowerID(small, value: value) == expected, "value \(value)")
            #expect(Run.value(small, flowerID: expected) == value, "\(expected) round-trips")
        }
        #expect(Run.flowerID(small, value: 4) == nil, "no flower 3")
        #expect(Run.flowerID(small, value: -1) == nil, "no value −1")
        let refused: [String] = ["f3", "f01", "F0", "Calm", "y", "", "f", "f-1", "f+1", " f0", "f0 ", "calm ", "CALM"]
        for text in refused { #expect(Run.value(small, flowerID: text) == nil, "\(text) is refused") }
        let wide: Level = try F.wide()
        #expect(Run.value(wide, flowerID: "f3") == 4 && Run.value(wide, flowerID: "f4") == nil, "four flowers")
        #expect(Run.flowerID(wide, value: 4) == "f3")
        let pair: Level = try F.pair()
        #expect(Run.value(pair, flowerID: "f2") == nil && Run.flowerID(pair, value: 3) == nil, "two flowers")
    }

    // MARK: Runs

    @Test func everyLoopOfSixLevelsMatchesTheIndependentEvaluation() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxCascade(), try F.cxWilt(), try F.cxLate(), try F.tight(),
                               try F.locked()]
        let expectedCounts: [Int] = [4_096, 9, 9, 9, 27, 64]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let every: [[Int]] = Plain.allLoops(level)
            #expect(every.count == expectedCounts[position], "\(level.id) loops")
            #expect(Set(every).count == every.count, "\(level.id) loops are distinct")
            var count: Int = 0
            for values in every { count += Self.mismatches(level, values) }
            #expect(count == 0, "\(level.id): phases, blooms, lone counts and judgements equal the plain run")
        }
    }

    @Test func pseudoRandomLoopsOfTheWideLevelMatchTheIndependentEvaluation() throws {
        let wide: Level = try F.wide()
        #expect(wide.flowerCount == 4 && wide.loop == 8, "eight slots of five values")
        var generator: LCG = LCG(seed: 1)
        var count: Int = 0
        var distinct: Set<[Int]> = []
        for _ in 0..<200 {
            var values: [Int] = []
            for _ in 0..<wide.loop { values.append(generator.next(5)) }
            distinct.insert(values)
            count += Self.mismatches(wide, values)
        }
        #expect(count == 0, "r03-g21-wide: 200 loops from the LCG (seed 1)")
        #expect(distinct.count > 100, "the sequence varies")
        for level in try F.all() {
            #expect(Self.mismatches(level, level.gusts) == 0, "\(level.id) start")
            #expect(Run.readout(level, level.startGusts).ticks.count == level.horizon + 1, "\(level.id): every tick")
        }
    }

    @Test func theFixtureStartRunEqualsTheModel() throws {
        let small: Level = try F.fxSmall()
        let readout: BloomReadout = Run.readout(small, small.startGusts)
        #expect(readout.ticks.count == 25, "ticks 0 … 24 although the run wilts at tick 8")
        let phases: [[Int]] = [[0, 0, 1], [1, 1, 2], [3, 2, 3], [4, 3, 4], [6, 4, 5], [7, 5, 6], [0, 6, 7],
                               [1, 7, 8], [3, 8, 0]]
        for tick in 0..<phases.count {
            #expect(readout.ticks[tick].tick == tick)
            #expect(readout.ticks[tick].phases == phases[tick], "phases at tick \(tick)")
        }
        for tick in 0...5 {
            #expect(readout.ticks[tick].bloomed.isEmpty, "no bloom at tick \(tick)")
            #expect(readout.ticks[tick].lone == [0, 0, 0], "no lone bloom by tick \(tick)")
        }
        #expect(readout.ticks[6].bloomed == [0], "flower 0 blooms alone at tick 6")
        #expect(readout.ticks[6].lone == [1, 0, 0], "its one allowed lone bloom")
        #expect(readout.ticks[7].bloomed.isEmpty && readout.ticks[7].lone == [1, 0, 0])
        #expect(readout.ticks[8].bloomed == [2], "flower 2 blooms alone at tick 8")
        #expect(readout.ticks[8].lone == [1, 0, 1], "beyond its stamina 0")
        #expect(readout.judgement == .wilted(tick: 8, flower: 2))
        #expect(Run.ticks(small, small.startGusts) == readout.ticks)
        #expect(small.startGusts == Self.loop("010101") && small.startGusts.line == "010101")
    }

    // MARK: Judgements

    @Test func namedJudgementsMatchTheIndependentEvaluation() throws {
        let small: Level = try F.fxSmall()
        let synced: BloomReadout = Run.readout(small, Self.loop("020202"))
        #expect(synced.judgement == .synced(tick: 8))
        #expect(synced.ticks[7].phases == [7, 10, 8] && synced.ticks[7].bloomed.isEmpty, "tick 7")
        #expect(synced.ticks[8].phases == [0, 0, 0], "every flower resets at tick 8")
        #expect(synced.ticks[8].bloomed == [0, 1, 2], "all three bloom together, in index order")
        #expect(synced.ticks[8].lone == [0, 0, 0], "a shared bloom is never lone")
        for tick in 9...12 { #expect(synced.ticks[tick].lone == [0, 0, 0], "no lone bloom in the hold, tick \(tick)") }
        #expect(Run.judge(small, small.startGusts) == .wilted(tick: 8, flower: 2))

        let cascade: Level = try F.cxCascade()
        let chain: BloomReadout = Run.readout(cascade, Self.loop("22"))
        #expect(chain.ticks[1].phases == [4, 0] && chain.ticks[1].bloomed == [1], "flower 1 alone at tick 1")
        #expect(chain.ticks[1].lone == [0, 1])
        #expect(chain.ticks[2].phases == [5, 2] && chain.ticks[2].bloomed.isEmpty)
        #expect(chain.ticks[3].phases == [0, 0], "both reset at tick 3")
        #expect(chain.ticks[3].bloomed == [0, 1], "flower 0's pollen pushes flower 1 into bloom in the same tick")
        #expect(chain.judgement == .synced(tick: 3))
        #expect(Run.judge(cascade, cascade.startGusts) == .wilted(tick: 3, flower: 0))

        let wilt: Level = try F.cxWilt()
        #expect(Run.physicalJudge(wilt, Self.loop("00")) == .wilted(tick: 1, flower: 1))
        #expect(Run.readout(wilt, Self.loop("00")).judgement == .wilted(tick: 1, flower: 1), "the readout is physical")
        #expect(Run.judge(wilt, Self.loop("00")) == .impossible, "the certified flag answers first")

        let late: Level = try F.cxLate()
        let lateRun: BloomReadout = Run.readout(late, Self.loop("00"))
        #expect(lateRun.judgement == .unsynced, "a sync too late for the hold")
        #expect(lateRun.ticks[6].bloomed.sorted() == [0, 1], "the common bloom at tick 6")
        #expect(Run.judge(late, Self.loop("00")) == .impossible)

        let tight: Level = try F.tight()
        let first: BloomReadout = Run.readout(tight, Self.loop("100"))
        #expect(first.judgement == .synced(tick: 4))
        #expect(first.ticks[4].phases == [0, 0])
        #expect(first.ticks[4].bloomed == [1, 0], "flower 1 blooms, its pollen pushes flower 0 (cascade order)")
        let tooLate: BloomReadout = Run.readout(tight, Self.loop("112"))
        #expect(tooLate.ticks[8].bloomed.sorted() == [0, 1], "the sync at tick 8")
        #expect(tooLate.judgement == .unsynced, "8 + hold 4 > horizon 9")
        let never: BloomReadout = Run.readout(tight, Self.loop("000"))
        #expect(never.judgement == .unsynced, "no sync by the horizon")
        var commonTicks: Int = 0
        for entry in never.ticks where entry.bloomed.count == 2 { commonTicks += 1 }
        #expect(commonTicks == 0, "000 never blooms in common")
        let inHold: BloomReadout = Run.readout(tight, Self.loop("222"))
        #expect(inHold.ticks[5].bloomed == [1, 0], "the sync at tick 5")
        #expect(inHold.ticks[8].bloomed == [1] && inHold.ticks[8].lone == [0, 2], "a lone bloom in the hold")
        #expect(inHold.judgement == .wilted(tick: 8, flower: 1))
        let before: BloomReadout = Run.readout(tight, Self.loop("002"))
        #expect(before.judgement == .wilted(tick: 8, flower: 1))
        var beforeCommon: Int = 0
        for tick in 0...8 where before.ticks[tick].bloomed.count == 2 { beforeCommon += 1 }
        #expect(beforeCommon == 0, "002 wilts before any sync")

        let locked: Level = try F.locked()
        #expect(Run.judge(locked, locked.startGusts) == .wilted(tick: 1, flower: 1))
        #expect(Run.judge(locked, Self.loop("02102")) == .synced(tick: 2), "one edit from the start")

        let named: [(level: Level, line: String)] = [
            (small, "020202"), (small, "010101"), (cascade, "22"), (cascade, "00"), (wilt, "00"), (late, "00"),
            (tight, "100"), (tight, "112"), (tight, "000"), (tight, "222"), (tight, "002"), (tight, "102"),
            (locked, "22102"), (locked, "02102"),
        ]
        #expect(named.count >= 8, "at least 8 fixed loops (SC-R03G2101-004)")
        for entry in named {
            #expect(Self.mismatches(entry.level, Self.digits(entry.line)) == 0, "\(entry.level.id) \(entry.line)")
        }
        let texts: [String] = [BloomJudgement.synced(tick: 8).canonicalText,
                               BloomJudgement.wilted(tick: 8, flower: 2).canonicalText,
                               BloomJudgement.unsynced.canonicalText, BloomJudgement.impossible.canonicalText]
        #expect(texts == ["synced:8", "wilted:8:2", "unsynced", "impossible"])
    }

    // MARK: Constraint form

    @Test func domainSizesAndGustsFromValues() throws {
        let small: Level = try F.fxSmall()
        #expect(Run.constraintCount(small) == 2)
        #expect(Run.domainSizes(small) == Array(repeating: 4, count: 6), "six 4s")
        #expect(Run.domainSizes(try F.cxCascade()) == [3, 3])
        #expect(Run.domainSizes(try F.cxWilt()) == [3, 3])
        #expect(Run.domainSizes(try F.cxLate()) == [3, 3])
        let locked: Level = try F.locked()
        #expect(Run.domainSizes(locked) == [4, 4, 4], "slots 1 and 3 omitted")
        #expect(Run.domainSizes(try F.wide()) == Array(repeating: 5, count: 8), "eight 5s")
        #expect(Run.gusts(small, values: [0, 2, 0, 2, 0, 2]) == Self.loop("020202"))
        #expect(Run.gusts(small, values: [0, 1, 0, 1, 0, 1]) == small.startGusts)
        #expect(Run.gusts(small, values: [3, 3, 3, 3, 3, 3]) == Self.loop("333333"))
        #expect(Run.gusts(locked, values: [2, 1, 2]) == locked.startGusts, "locked slots as stored")
        #expect(Run.gusts(locked, values: [0, 1, 3]) == Self.loop("02103"))
        #expect(Run.gusts(small, values: [0, 2, 0, 4, 0, 2]) == nil, "a value 4 is outside its domain")
        #expect(Run.gusts(small, values: [0, 2, 0, -1, 0, 2]) == nil, "a value −1 is outside its domain")
        #expect(Run.gusts(small, values: [0, 2, 0, 2, 0]) == nil, "one value short")
        #expect(Run.gusts(small, values: [0, 2, 0, 2, 0, 2, 0]) == nil, "one value too many")
        #expect(Run.gusts(locked, values: [0, 1, 3, 0, 0]) == nil, "values for the locked slots are not taken")
        #expect(Run.gusts(try F.cxWilt(), values: [3, 0]) == nil, "two flowers: values 0 … 2")
    }

    @Test func constraintFormEqualsTheBruteForceCheckOnEveryPrefix() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxCascade(), try F.cxWilt(), try F.cxLate(), try F.tight(),
                               try F.locked()]
        let expectedSolutions: [Int] = [68, 1, 0, 0, 5, 16]
        let expectedPrefixes: [Int] = [5_461, 13, 13, 13, 40, 85]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let sizes: [Int] = Run.domainSizes(level)
            let base: Int = level.flowerCount + 1
            // Every prefix of a syncing assignment, from the independent evaluation of every loop.
            var solutionPrefixes: Set<[Int]> = []
            var solutions: Int = 0
            for full in Plain.allLoops(level) where Plain.run(level, full).judgement.hasPrefix("synced:") {
                solutions += 1
                let values: [Int] = Self.freeValues(level, full)
                for cut in 0...values.count { solutionPrefixes.insert(Array(values[0..<cut])) }
            }
            var prefixes: Int = 0
            var inexact: Int = 0
            var different: Int = 0
            var unsound: Int = 0
            var unreported: Int = 0
            for cut in 0...sizes.count {
                for prefix in Self.vectors(cut, base: base) {
                    prefixes += 1
                    let first: Int? = Run.firstViolation(level, prefix: prefix)
                    let flags: [Bool] = Self.bruteFlags(level, prefix: prefix)
                    if first != Self.bruteFirst(flags) { different += 1 }
                    for constraint in 0..<2 {
                        let violated: Bool = Run.violates(level, prefix: prefix, constraint: constraint)
                        if violated != flags[constraint] { different += 1 }
                    }
                    if let reported = first, !Run.violates(level, prefix: prefix, constraint: reported) {
                        unreported += 1
                    }
                    // Refuted correctly: every completion of a refuted prefix fails to sync.
                    if first != nil && solutionPrefixes.contains(prefix) { unsound += 1 }
                    guard cut == sizes.count else { continue }
                    let full: [Int] = Self.fullValues(level, free: prefix)
                    let syncs: Bool = Plain.run(level, full).judgement.hasPrefix("synced:")
                    if (first == nil) != syncs { inexact += 1 }
                    if Run.gusts(level, values: prefix) != GustLoop(values: full) { different += 1 }
                }
            }
            #expect(prefixes == expectedPrefixes[position], "\(level.id) prefixes")
            #expect(solutions == expectedSolutions[position], "\(level.id) solutions")
            #expect(different == 0, "\(level.id): equal to the brute-force check written here")
            #expect(inexact == 0, "\(level.id): a full prefix is refuted exactly when it does not sync")
            #expect(unsound == 0, "\(level.id): every refuted prefix has no syncing completion")
            #expect(unreported == 0, "\(level.id): violates is true for every reported constraint")
        }
    }

    @Test func noPrefixOfASolutionIsRefuted() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxCascade(), try F.tight(), try F.locked(), try F.pair(),
                               try F.trio(), try F.quad()]
        let expectedSolutions: [Int] = [68, 1, 5, 16, 2, 3, 9]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            var refuted: Int = 0
            var solving: Int = 0
            for full in Plain.allLoops(level) where Plain.run(level, full).judgement.hasPrefix("synced:") {
                solving += 1
                let values: [Int] = Self.freeValues(level, full)
                for cut in 0...values.count where Run.firstViolation(level, prefix: Array(values[0..<cut])) != nil {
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
        #expect(Run.firstViolation(small, prefix: [0, 2]) == nil, "no bloom before tick 6")
        #expect(Run.firstViolation(small, prefix: [0, 1, 0, 1, 0, 1]) == 1, "the start wilts")
        #expect(Run.firstViolation(small, prefix: [0, 2, 0, 2, 0, 2]) == nil, "the nearest syncing loop")
        #expect(Run.firstViolation(small, prefix: [0, 2, 0, 2, 0, 2, 9]) == nil, "entries past the variables")
        #expect(Run.violates(small, prefix: [0, 1, 0, 1, 0, 1], constraint: 1))
        #expect(!Run.violates(small, prefix: [0, 1, 0, 1, 0, 1], constraint: 0), "a wilt, not a late sync")
        #expect(!Run.violates(small, prefix: [], constraint: 2), "no constraint 2")
        #expect(!Run.violates(small, prefix: [], constraint: -1), "no constraint −1")
        #expect(Run.firstViolation(small, prefix: [0, 4]) == nil, "a value outside 0 … 3 violates nothing")
        #expect(Run.firstViolation(small, prefix: [0, 0, 0, 0, 0, 0, 0]) == nil, "a prefix too long violates nothing")
        let wilt: Level = try F.cxWilt()
        #expect(Run.firstViolation(wilt, prefix: []) == nil, "tick 1 needs slot 0")
        #expect(Run.firstViolation(wilt, prefix: [0]) == 1, "flower 1 wilts at tick 1")
        #expect(Run.firstViolation(wilt, prefix: [2]) == 1)
        let late: Level = try F.cxLate()
        #expect(Run.firstViolation(late, prefix: [0]) == nil)
        #expect(Run.firstViolation(late, prefix: [0, 0]) == 0, "a late sync")
        #expect(Run.violates(late, prefix: [0, 0], constraint: 0) && !Run.violates(late, prefix: [0, 0], constraint: 1))
        let cascade: Level = try F.cxCascade()
        #expect(Run.firstViolation(cascade, prefix: [2, 2]) == nil, "the one syncing loop")
        #expect(Run.firstViolation(cascade, prefix: [0, 0]) == 1, "wilted at tick 3")
        let tight: Level = try F.tight()
        #expect(Run.firstViolation(tight, prefix: [1, 0, 0]) == nil, "synced:4")
        #expect(Run.firstViolation(tight, prefix: [0, 0, 0]) == 0, "no sync")
        #expect(Run.firstViolation(tight, prefix: [1, 1, 2]) == 0, "a sync at tick 8, too late")
        #expect(Run.firstViolation(tight, prefix: [2, 2, 2]) == 1, "a wilt in the hold")
        #expect(Run.firstViolation(tight, prefix: [0, 0, 2]) == 1, "a wilt before any sync")
        let locked: Level = try F.locked()
        #expect(Run.firstViolation(locked, prefix: []) == nil)
        #expect(Run.firstViolation(locked, prefix: [2]) == 1, "the start's slot 0 wilts flower 1 at tick 1")
        #expect(Run.firstViolation(locked, prefix: [0, 1, 2]) == nil, "02102 syncs at tick 2")
    }

    // MARK: Moves

    @Test func movesAtTheFixtureStart() throws {
        let small: Level = try F.fxSmall()
        let start: GustLoop = small.startGusts
        let moves: [GustEdit] = Run.moves(small, start)
        var expected: [GustEdit] = []
        let current: [Int] = [0, 1, 0, 1, 0, 1]
        for slot in 0..<6 {
            for value in 0...3 where value != current[slot] { expected.append(GustEdit(slot: slot, value: value)) }
        }
        #expect(moves == expected, "s0 values 1, 2, 3; s1 values 0, 2, 3; … s5 values 0, 2, 3")
        #expect(moves.count == 18)
        #expect(moves.first == GustEdit(slot: 0, value: 1) && moves.last == GustEdit(slot: 5, value: 3))
        let locked: Level = try F.locked()
        let lockedMoves: [GustEdit] = Run.moves(locked, locked.startGusts)
        #expect(lockedMoves.count == 9, "slots 0, 2 and 4, three values each")
        var lockedSlots: [Int] = []
        for move in lockedMoves where !lockedSlots.contains(move.slot) { lockedSlots.append(move.slot) }
        #expect(lockedSlots == [0, 2, 4], "the locked slots 1 and 3 have no edit")
        let wide: Level = try F.wide()
        let wideMoves: Int = Run.moves(wide, wide.startGusts).count
        #expect(wideMoves == 32, "wide: 8 free slots · 4 values, the largest move set a level allows")
        #expect(Run.applied(small, start, GustEdit(slot: 6, value: 1)) == nil, "slot 6")
        #expect(Run.applied(small, start, GustEdit(slot: -1, value: 1)) == nil, "slot −1")
        #expect(Run.applied(small, start, GustEdit(slot: 0, value: 4)) == nil, "value 4")
        #expect(Run.applied(small, start, GustEdit(slot: 0, value: -1)) == nil, "value −1")
        #expect(Run.applied(small, start, GustEdit(slot: 1, value: 1)) == nil, "the current value")
        #expect(Run.applied(locked, locked.startGusts, GustEdit(slot: 1, value: 0)) == nil, "a locked slot")
        #expect(Run.applied(locked, locked.startGusts, GustEdit(slot: 3, value: 1)) == nil, "a locked slot")
        let one: GustLoop? = Run.applied(small, start, GustEdit(slot: 1, value: 2))
        #expect(one == Self.loop("020101"), "s1 to f1")
        guard let first = one else { return }
        let two: GustLoop? = Run.applied(small, first, GustEdit(slot: 3, value: 2))
        #expect(two == Self.loop("020201"))
        guard let second = two else { return }
        let three: GustLoop? = Run.applied(small, second, GustEdit(slot: 5, value: 2))
        #expect(three == Self.loop("020202"), "three edits reach the nearest syncing loop")
        let back: GustLoop? = Run.applied(small, first, GustEdit(slot: 1, value: 1))
        #expect(back == start, "setting it back restores the start")
        #expect(Run.applied(locked, locked.startGusts, GustEdit(slot: 0, value: 0)) == Self.loop("02102"))
    }

    @Test func movesAndAppliedEqualThePlainRuleOnEveryLoop() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxCascade(), try F.tight(), try F.locked()]
        for level in levels {
            let every: [[Int]] = Plain.allLoops(level)
            #expect(!every.isEmpty, "\(level.id) is enumerated")
            var different: Int = 0
            for values in every {
                let gusts: GustLoop = GustLoop(values: values)
                let plain: [(slot: Int, value: Int)] = Self.plainMoves(level, values)
                let moves: [GustEdit] = Run.moves(level, gusts)
                if moves.count != plain.count {
                    different += 1
                    continue
                }
                for index in 0..<plain.count {
                    let edit: GustEdit = moves[index]
                    if edit.slot != plain[index].slot || edit.value != plain[index].value { different += 1 }
                    var next: [Int] = values
                    next[plain[index].slot] = plain[index].value
                    if Run.applied(level, gusts, edit) != GustLoop(values: next) { different += 1 }
                }
            }
            #expect(different == 0, "\(level.id): moves and applied equal the plain edits")
        }
    }

    // MARK: Malformed loops (contract §Malformed loops)

    @Test func malformedLoopsNeverTrap() throws {
        let small: Level = try F.fxSmall()
        // Each malformed loop and the well-formed loop it reads as: a missing slot is calm, extra slots are ignored,
        // a value outside 1 … 3 is calm.
        let cases: [(odd: GustLoop, normal: GustLoop, label: String)] = [
            (GustLoop(values: []), Self.loop("000000"), "length 0"),
            (GustLoop(values: [2]), Self.loop("200000"), "length 1"),
            (GustLoop(values: [-1]), Self.loop("000000"), "length 1, value −1"),
            (GustLoop(values: [0, 2, 0, 2, 0, 2, 1, 1, 1]), Self.loop("020202"), "length 9"),
            (GustLoop(values: [0, -1, 0, 9, 0, 2]), Self.loop("000002"), "values −1 and 9"),
            (GustLoop(values: [Int.min, 2, Int.max, 2, 4, 2]), Self.loop("020202"), "extreme values and 4"),
            (GustLoop(values: [9, 9, 9, 9, 9, 9, 9, 9, 9]), Self.loop("000000"), "length 9 of 9s"),
        ]
        for entry in cases {
            let odd: GustLoop = entry.odd
            let normal: GustLoop = entry.normal
            #expect(Run.ticks(small, odd) == Run.ticks(small, normal), "\(entry.label): ticks")
            #expect(Run.readout(small, odd) == Run.readout(small, normal), "\(entry.label): readout")
            #expect(Run.readout(small, odd).ticks.count == 25, "\(entry.label): every tick")
            #expect(Run.judge(small, odd) == Run.judge(small, normal), "\(entry.label): judge")
            #expect(Run.physicalJudge(small, odd) == Run.physicalJudge(small, normal), "\(entry.label)")
            #expect(Run.readoutHash(small, odd).count == 64, "\(entry.label): a hash")
            for flower in 0..<3 {
                #expect(!Run.describe(small, odd, flower: flower).isEmpty, "\(entry.label) f\(flower)")
            }
            #expect(Run.describe(small, odd, flower: 3).isEmpty, "\(entry.label): no flower 3")
            #expect(!Run.describe(small, odd, tick: 24).isEmpty, "\(entry.label): tick 24")
            #expect(Run.describe(small, odd, tick: 25).isEmpty, "\(entry.label): no tick 25")
        }
        #expect(Run.judge(small, GustLoop(values: [0, 2, 0, 2, 0, 2, 1, 1, 1])) == .synced(tick: 8), "extra slots")
        let certified: Level = try F.cxWilt()
        #expect(Run.judge(certified, GustLoop(values: [])) == .impossible, "certified, whatever the loop")
        #expect(Run.physicalJudge(certified, GustLoop(values: [7, 7, 7])) == .wilted(tick: 1, flower: 1))
        let loop: GustLoop = GustLoop(values: [1, 2, 3])
        #expect(loop.gust(atTick: 0) == 1 && loop.gust(atTick: 4) == 2 && loop.gust(atTick: 5) == 3, "the ring")
        #expect(loop.gust(atTick: -1) == 3, "a negative tick wraps")
        #expect(GustLoop(values: []).gust(atTick: 3) == 0, "an empty loop is calm")
        #expect(loop.line == "123" && GustLoop(values: []).line == "")
    }

    // MARK: Hashes

    /// The readout text of the fixture's start, from the independent model.
    static let startText: String = "garden 3 loop 6 hold 4 horizon 24\n"
        + "flowers 0:8,0,1;1:12,0,1;2:9,1,0\n"
        + "links 1>2+1\n"
        + "gusts 010101\n"
        + "ticks 0,0,1//0,0,0;1,1,2//0,0,0;3,2,3//0,0,0;4,3,4//0,0,0;6,4,5//0,0,0;"
        + "7,5,6//0,0,0;0,6,7/0/1,0,0;1,7,8//1,0,0;3,8,0/2/1,0,1;4,9,1//1,0,1;"
        + "6,10,2//1,0,1;7,11,3//1,0,1;0,0,5/0,1/2,1,1;1,1,6//2,1,1;3,2,7//2,1,1;"
        + "4,3,8//2,1,1;6,4,0/2/2,1,2;7,5,1//2,1,2;0,6,2/0/3,1,2;1,7,3//3,1,2;3,8,4//3,1,2;"
        + "4,9,5//3,1,2;6,10,6//3,1,2;7,11,7//3,1,2;0,0,0/0,1,2/3,1,2\n"
        + "judgement wilted:8:2\n"

    @Test func readoutHashIsPinnedAndHashesTheReadout() throws {
        let small: Level = try F.fxSmall()
        #expect(Self.plainReadoutText(small, small.gusts) == Self.startText, "the independent text")
        let start: String = Run.readoutHash(small, small.startGusts)
        let solved: String = Run.readoutHash(small, Self.loop("020202"))
        #expect(start == StableHash.sha256Hex(Array(Self.startText.utf8)), "the hash of the independent start text")
        let syncedText: String = Self.plainReadoutText(small, Self.digits("020202"))
        #expect(syncedText.hasSuffix("\njudgement synced:8\n"))
        #expect(solved == StableHash.sha256Hex(Array(syncedText.utf8)), "the hash of the synced text")
        #expect(start.count == 64 && solved.count == 64 && start != solved)
        // Every loop of the four levels whose cascade order is the index order.
        let levels: [Level] = [small, try F.cxCascade(), try F.cxWilt(), try F.cxLate()]
        for level in levels {
            var different: Int = 0
            for values in Plain.allLoops(level) {
                let plain: String = Self.plainReadoutText(level, values)
                let hash: String = Run.readoutHash(level, GustLoop(values: values))
                if hash != StableHash.sha256Hex(Array(plain.utf8)) { different += 1 }
            }
            #expect(different == 0, "\(level.id): every readout hash equals the independent text's")
        }
        let wilt: Level = try F.cxWilt()
        let wiltText: String = Self.plainReadoutText(wilt, wilt.gusts)
        #expect(wiltText.hasSuffix("\njudgement wilted:1:1\n"), "the readout hash uses the physical judgement")
        #expect(Run.readoutHash(wilt, wilt.startGusts) == StableHash.sha256Hex(Array(wiltText.utf8)))
        let pairText: String = Self.plainReadoutText(try F.pair(), [2, 0, 1])
        #expect(pairText.contains("\nlinks 1>0+2\n"))
        checkPin("readout r03-g21-fx-small 010101", start, Self.pinnedStartReadout)
        checkPin("readout r03-g21-fx-small 020202", solved, Self.pinnedSyncedReadout)
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableLoop() throws {
        let small: Level = try F.fxSmall()
        let walk: (text: String, states: Int)? = Self.plainDigestText(small, limit: 4_096)
        #expect(walk?.states == 4_096, "4,096 reachable loops")
        let text: String = walk?.text ?? ""
        let firstLines: String = "010101 wilted:8:2\n" + "110101 wilted:8:2\n" + "210101 wilted:8:2\n"
            + "310101 wilted:7:2\n"
        #expect(text.hasPrefix(firstLines), "the first four lines")
        #expect(text.contains("\n020202 synced:8\n"), "the nearest syncing loop is reached")

        let levels: [Level] = [small, try F.cxCascade(), try F.cxWilt(), try F.cxLate(), try F.pair(), try F.trio(),
                               try F.quad(), try F.locked(), try F.tight()]
        let reachable: [Int] = [4_096, 9, 9, 9, 27, 256, 625, 64, 27]
        var digests: [String: String] = [:]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let plain: (text: String, states: Int)? = Self.plainDigestText(level, limit: 4_096)
            #expect(plain?.states == reachable[index], "\(level.id) reachable loops")
            var expected: String? = nil
            if let plainText = plain?.text { expected = StableHash.sha256Hex(Array(plainText.utf8)) }
            let digest: String? = Run.judgementDigest(level)
            #expect(digest == expected, "\(level.id): the digest hashes the independent text")
            #expect(digest?.count == 64, "\(level.id) digest")
            digests[level.id] = digest ?? "nil"
            checkPin("digest " + level.id, digest ?? "nil", Self.pinnedDigests[level.id] ?? "RECORD")
        }
        let cascadeText: String = Self.plainDigestText(try F.cxCascade(), limit: 4_096)?.text ?? ""
        #expect(cascadeText.hasPrefix("00 wilted:3:0\n"), "the start first")
        #expect(cascadeText.contains("\n22 synced:3\n"))
        let wiltText: String = Self.plainDigestText(try F.cxWilt(), limit: 4_096)?.text ?? ""
        let certifiedLines: String = "00 impossible\n10 impossible\n20 impossible\n01 impossible\n02 impossible\n"
            + "11 impossible\n12 impossible\n21 impossible\n22 impossible\n"
        #expect(wiltText == certifiedLines, "the certified verdict on all nine loops")
        let sameText: Bool = digests["r03-g21-cx-wilt"] == digests["r03-g21-cx-late"]
        #expect(sameText, "cx-wilt and cx-late list the same nine impossible lines")
        #expect(Run.judgementDigest(try F.wide()) == nil, "wide: 390,625 loops")
    }

    // MARK: Descriptions

    @Test func descriptionsNameCyclesPhasesStaminaLinksBloomsAndLoneCounts() throws {
        let small: Level = try F.fxSmall()
        let start: GustLoop = small.startGusts
        // Flower 1: cycle 12, start phase 0, stamina 1, a link to flower 2 with nudge 1.
        let flower1: String = Run.describe(small, start, flower: 1)
        let flower1Numbers: [Int] = Self.numbers(flower1)
        #expect(flower1Numbers.contains(12) && flower1Numbers.contains(1) && flower1Numbers.contains(2), "\(flower1)")
        // Flower 0 is gusted in slots 1, 3 and 5 of the start.
        let flower0: String = Run.describe(small, start, flower: 0)
        let flower0Numbers: [Int] = Self.numbers(flower0)
        #expect(flower0Numbers.contains(8) && flower0Numbers.contains(3) && flower0Numbers.contains(5), "\(flower0)")
        #expect(flower0 != Run.describe(small, Self.loop("020202"), flower: 0), "the gusting slots are named")
        #expect(Run.describe(small, start, flower: 3) == "" && Run.describe(small, start, flower: -1) == "")
        #expect(Run.describe(small, start, tick: 25) == "" && Run.describe(small, start, tick: -1) == "")

        // Tick 6 of the start: phases 0, 6, 7; flower 0 blooms alone; lone counts 1, 0, 0.
        let tick6: String = Run.describe(small, start, tick: 6)
        let tick6Numbers: [Int] = Self.numbers(tick6)
        #expect(tick6Numbers.contains(6) && tick6Numbers.contains(7) && tick6Numbers.contains(0), "\(tick6)")
        #expect(tick6.lowercased().contains("bloom"), "\(tick6): the bloom is named")
        // Tick 8 of 020202: every flower blooms together.
        let shared: String = Run.describe(small, Self.loop("020202"), tick: 8).lowercased()
        let namesShared: Bool = shared.contains("shared") || shared.contains("together") || shared.contains("all")
            || shared.contains("every")
        #expect(namesShared, "\(shared): the shared bloom is named")
        #expect(shared != tick6.lowercased())

        let colours: [String] = ["red", "green", "blue", "yellow", "orange", "purple", "cyan", "magenta", "white",
                                 "black", "gold", "silver", "amber", "violet", "pink", "grey", "gray"]
        for level in try F.all() {
            var texts: [String] = []
            var everyOne: [Int] = level.gusts
            for slot in Self.plainFree(level) { everyOne[slot] = 1 }
            let loops: [[Int]] = [level.gusts, everyOne]
            for values in loops {
                let gusts: GustLoop = GustLoop(values: values)
                let ticks: [Plain.Tick] = Plain.run(level, values).ticks
                for flower in 0..<level.flowerCount {
                    let text: String = Run.describe(level, gusts, flower: flower)
                    let found: [Int] = Self.numbers(text)
                    #expect(found.contains(level.periods[flower]), "\(level.id) f\(flower): its cycle")
                    #expect(found.contains(level.phases[flower]), "\(level.id) f\(flower): its start phase")
                    #expect(found.contains(level.stamina[flower]), "\(level.id) f\(flower): its stamina")
                    for link in 0..<level.linkFrom.count where level.linkFrom[link] == flower {
                        let target: Bool = found.contains(level.linkTo[link])
                        #expect(target && found.contains(level.linkNudge[link]), "\(level.id) f\(flower): link \(link)")
                    }
                    for slot in 0..<level.loop where values[slot] == flower + 1 {
                        #expect(found.contains(slot), "\(level.id) f\(flower): gusted in slot \(slot)")
                    }
                    texts.append(text)
                }
                for tick in 0...level.horizon {
                    let text: String = Run.describe(level, gusts, tick: tick)
                    let found: [Int] = Self.numbers(text)
                    #expect(found.contains(tick), "\(level.id) tick \(tick)")
                    var named: Bool = true
                    for value in ticks[tick].phases where !found.contains(value) { named = false }
                    for value in ticks[tick].lone where !found.contains(value) { named = false }
                    for value in ticks[tick].bloomedSet where !found.contains(value) { named = false }
                    for value in level.stamina where !found.contains(value) { named = false }
                    #expect(named, "\(level.id) tick \(tick): phases, blooms, lone counts and stamina")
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
