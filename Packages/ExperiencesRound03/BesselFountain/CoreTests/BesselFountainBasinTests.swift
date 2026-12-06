// BesselFountainBasinTests — feature R03-G07-01 T-R03G0701-008 (FR-R03G0701-004 … 007, 011; SC-R03G0701-004, 007;
// research D3; analysis A2). Every height of every setting of three levels (R 8, 12 and 16) against a plain loop over
// the test's own copy of the drum-mode table, every reachable board of every fixture judged equal to an independent
// evaluation, eleven named boards with worked facts, the prefix form against brute force over every completion of
// every partial assignment (soundness, per-constraint agreement and exactness), the search domains and prefix
// assignment, the slot and crown texts (fewest mode-dial steps equal to `RingTurns.distance`), and the pinned readout
// hash and judgement digest with the digest's limit.
//
// Independence: the evaluation never calls the basin or `DrumModes`. Heights are Σ level · table[mode − 1][k] over the
// literal rows below (round-half-away-from-zero of 1,024 · J₀(j₀,ₙ k / R), computed outside the repository with a power
// series on 2026-12-06; the R = 8 rows are the spec's fixture table); crowns and lids are re-checked over every ring;
// the reachable boards come from a separate breadth-first walk with its own move list and dial arithmetic.
//
// Boards (worked out before the run with an independent model of the rules):
// - r03-g07-fx-small at (3, +1), (2, −1) rises with heights 0, −160, −458, −528, −193, 343, 658, 499, 0; its start
//   is crown.3 (every height 0); (1, −2), (2, 0) sinks the centre to −2,048: crown.0.
// - bf-short (fx-small with crown (6, 659 … 768)) at the same setting is one unit short at ring 6: crown.6.
// - bf-02-lid at (1, +1) passes its only crown with 1,024 but touches lid 0 at rings 2 and 3 (934, 826): lid.0.2.
// - bf-06-fixed-jet at (1, +2), (4, +1), (2, −1) rises; the fixed slot supplies all 2,048 of the jet crown.
// - bf-ceiling (lid (2 … 3, ceiling 592)) at (2, +1) touches at ring 2 exactly (592): lid.0.2; with ceiling 593
//   (bf-ceiling-up) it rises.
// - bf-04-greedy at (3, +2), (1, +1) rises with ring 6 at −44; at (2, 0), (1, +3) ring 6 stands at 2,058: crown.6.
// - bf-08-sixteen at (2, −1), (4, +2), (5, −2) rises (R 16).
// - Digest: r03-g07-fx-small reaches 63 boards; bf-10-rim 2,180 (defined); bf-big (three full slots over every mode,
//   L 3, pump 12) reaches 42,875 (nil).
//
// Pinning rule (tasks.md T-R03G0701-008): a pinned value "RECORD" prints the computed hash and records an issue; the
// lead pins the value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
@testable import BesselFountainCore

@Suite struct BesselFountainBasinTests {
    typealias Level = BesselFountainLevel
    typealias Basin = BesselFountainBasin
    typealias Fixtures = BesselFountainLevelTests
    typealias E = BesselFountainError

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g07-fx-small rising board (3, +1), (2, −1). "RECORD" until the lead pins the
    /// value printed by two agreeing host runs; the test records an issue while it is "RECORD".
    static let pinnedRisingReadout: String =
        "d72ccd343b07d991df3c675852ced81264e5af0a54b60177389edfc6d7a0cf6b"
    /// The pinned judgement digest of r03-g07-fx-small (63 boards). "RECORD" until the lead pins the value printed by
    /// two agreeing host runs; the test records an issue while it is "RECORD".
    static let pinnedSmallDigest: String =
        "eecd4978b3d5ffb4b042f1ec60b1dafcb18fea685f4610db0f55e038ca164050"

    // MARK: The test's own drum-mode table (rows mode 1 … 5, columns ring 0 … R)

    /// D₈(n, k), the spec's fixture table.
    static let table8: [[Int]] = [
        [1_024, 1_001, 934, 826, 686, 522, 346, 168, 0],
        [1_024, 906, 592, 188, -172, -382, -393, -237, 0],
        [1_024, 746, 134, -340, -365, -39, 265, 262, 0],
        [1_024, 539, -248, -346, 124, 289, -52, -253, 0],
        [1_024, 309, -410, 27, 277, -168, -137, 216, 0],
    ]
    /// D₁₂(n, k).
    static let table12: [[Int]] = [
        [1_024, 1_014, 983, 934, 866, 783, 686, 579, 464, 346, 227, 110, 0],
        [1_024, 971, 819, 592, 324, 57, -172, -333, -408, -393, -303, -162, 0],
        [1_024, 895, 557, 134, -224, -402, -365, -166, 84, 265, 301, 192, 0],
        [1_024, 791, 250, -248, -410, -211, 124, 304, 208, -52, -240, -207, 0],
        [1_024, 664, -44, -410, -190, 212, 277, -16, -250, -137, 140, 209, 0],
    ]
    /// D₁₆(n, k).
    static let table16: [[Int]] = [
        [1_024, 1_018, 1_001, 973, 934, 884, 826, 760, 686, 606, 522, 435, 346, 257, 168, 82, 0],
        [1_024, 994, 906, 768, 592, 393, 188, -5, -172, -301, -382, -412, -393, -332, -237, -122, 0],
        [1_024, 950, 746, 453, 134, -148, -340, -412, -365, -225, -39, 140, 265, 307, 262, 148, 0],
        [1_024, 890, 539, 107, -248, -408, -346, -127, 124, 285, 289, 149, -52, -211, -253, -165, 0],
        [1_024, 813, 309, -189, -410, -285, 27, 271, 277, 71, -168, -255, -137, 78, 216, 175, 0],
    ]

    /// The test's row of mode `mode` (1 … 5) for `rings` 8, 12 or 16.
    static func row(_ rings: Int, _ mode: Int) -> [Int] {
        if rings == 8 { return table8[mode - 1] }
        if rings == 12 { return table12[mode - 1] }
        return table16[mode - 1]
    }

    // MARK: Levels of the basin tests

    /// bf-short: r03-g07-fx-small with its outer crown needing 659 … 768 (its rising board is one unit short).
    static func short() throws(E) -> Level {
        try Level(id: "bf-short", rings: 8, limit: 2, pump: 3, slots: Fixtures.baseSlots,
                  crowns: [Fixtures.crown(0, -128, 128), Fixtures.crown(3, -640, -384), Fixtures.crown(6, 659, 768)],
                  lids: Fixtures.baseLids, budget: 6)
    }

    /// bf-ceiling (`ceiling` 592) and bf-ceiling-up (593): bf-02-lid's basin with the lid (2 … 3) at `ceiling`.
    static func ceiling(_ ceiling: Int) throws(E) -> Level {
        try Level(id: ceiling == 592 ? "bf-ceiling" : "bf-ceiling-up", rings: 8, limit: 2, pump: 2,
                  slots: [Fixtures.slot(.full, [1, 2], 1, 0)], crowns: [Fixtures.crown(0, 896, 1_152)],
                  lids: [Fixtures.lid(2, 3, ceiling)], budget: 4)
    }

    /// bf-big: R 8, L 3, pump 12, three full slots over modes 1 … 5 (42,875 settings, all within the pump).
    static func big() throws(E) -> Level {
        let every: FountainSlot = Fixtures.slot(.full, [1, 2, 3, 4, 5], 1, 0)
        return try Level(id: "bf-big", rings: 8, limit: 3, pump: 12, slots: [every, every, every],
                         crowns: [Fixtures.crown(0, 5_000, 6_000)], lids: [], budget: 60)
    }

    /// The basin tests' levels: the ten fixtures, then bf-short, bf-ceiling and bf-ceiling-up.
    static func judgedLevels() throws(E) -> [Level] {
        var levels: [Level] = try Fixtures.fixtures()
        levels.append(try short())
        levels.append(try ceiling(592))
        levels.append(try ceiling(593))
        return levels
    }

    /// The setting of (mode, level) pairs.
    static func setting(_ pairs: [[Int]]) -> FountainSetting {
        var terms: [DrumTerm] = []
        for pair in pairs { terms.append(DrumTerm(mode: pair[0], level: pair[1])) }
        return FountainSetting(slots: terms)
    }

    // MARK: Independent evaluation

    /// A judgement recomputed independently: heights, crowns as [height, passed 0 or 1], contacts as [lid, ring], the
    /// pump in use and the reason as "-", "crown.<ring>" or "lid.<lid>.<ring>".
    struct Brute: Equatable {
        let heights: [Int]
        let crowns: [[Int]]
        let contacts: [[Int]]
        let pump: Int
        let reason: String
    }

    /// Every ring's height: Σ level · row(mode)[k] on plain integers.
    static func bruteHeights(_ level: Level, _ terms: [DrumTerm]) -> [Int] {
        var heights: [Int] = Array(repeating: 0, count: level.rings + 1)
        for term in terms {
            let shape: [Int] = row(level.rings, term.mode)
            for ring in 0...level.rings { heights[ring] += term.level * shape[ring] }
        }
        return heights
    }

    /// The independent judgement of `terms`.
    static func brute(_ level: Level, _ terms: [DrumTerm]) -> Brute {
        let heights: [Int] = bruteHeights(level, terms)
        var crowns: [[Int]] = []
        var reason: String = "-"
        for crown in level.crowns {
            let height: Int = heights[crown.ring]
            let passed: Bool = crown.low <= height && height <= crown.high
            crowns.append([height, passed ? 1 : 0])
            if !passed, reason == "-" { reason = "crown.\(crown.ring)" }
        }
        var contacts: [[Int]] = []
        for index in 0..<level.lids.count {
            for ring in 0...level.rings where ring >= level.lids[index].first && ring <= level.lids[index].last {
                if heights[ring] >= level.lids[index].ceiling { contacts.append([index, ring]) }
            }
        }
        if reason == "-", let first = contacts.first { reason = "lid.\(first[0]).\(first[1])" }
        var pump: Int = 0
        for term in terms { pump += term.level < 0 ? -term.level : term.level }
        return Brute(heights: heights, crowns: crowns, contacts: contacts, pump: pump, reason: reason)
    }

    /// The text of a reported reason: "-", "crown.<ring>" or "lid.<lid>.<ring>".
    static func reasonText(_ reason: FountainReason?) -> String {
        switch reason {
        case .none: return "-"
        case let .crownUnmet(ring)?: return "crown.\(ring)"
        case let .lidContact(lid, ring)?: return "lid.\(lid).\(ring)"
        }
    }

    /// The kernel's judgement in the independent form.
    static func kernel(_ level: Level, _ judgement: FountainJudgement) -> Brute {
        var crowns: [[Int]] = []
        for state in judgement.crowns { crowns.append([state.height, state.passed ? 1 : 0]) }
        var contacts: [[Int]] = []
        for contact in judgement.lidContacts {
            switch contact {
            case let .lidContact(lid, ring): contacts.append([lid, ring])
            case let .crownUnmet(ring): contacts.append([-1, ring])
            }
        }
        return Brute(heights: judgement.heights, crowns: crowns, contacts: contacts, pump: judgement.pumpUsed,
                     reason: reasonText(judgement.reason))
    }

    /// The search domain of slot `index` read from the level's fields: the fixed term, or every allowed mode in list
    /// order with every level −L … L.
    static func bruteDomain(_ level: Level, _ index: Int) -> [DrumTerm] {
        let fountainSlot: FountainSlot = level.slots[index]
        if fountainSlot.kind == .fixed { return [DrumTerm(mode: fountainSlot.mode, level: fountainSlot.level)] }
        var result: [DrumTerm] = []
        for mode in fountainSlot.modes {
            var value: Int = -level.limit
            while value <= level.limit {
                result.append(DrumTerm(mode: mode, level: value))
                value += 1
            }
        }
        return result
    }

    /// Every setting of the product of the slots' domains (slot 0 slowest), by an odometer.
    static func allSettings(_ level: Level) -> [[DrumTerm]] {
        var domains: [[DrumTerm]] = []
        for index in 0..<level.slots.count { domains.append(bruteDomain(level, index)) }
        var digits: [Int] = Array(repeating: 0, count: domains.count)
        var result: [[DrumTerm]] = []
        while true {
            var terms: [DrumTerm] = []
            for index in 0..<domains.count { terms.append(domains[index][digits[index]]) }
            result.append(terms)
            var position: Int = domains.count - 1
            while position >= 0 {
                digits[position] += 1
                if digits[position] < domains[position].count { break }
                digits[position] = 0
                position -= 1
            }
            if position < 0 { return result }
        }
    }

    /// One dial step on plain integers, or nil where refused (a level beyond ±L, or a raise of |level| over the pump).
    static func bruteStep(_ level: Level, _ terms: [DrumTerm], _ slot: Int, _ modeDial: Bool,
                          _ direction: Int) -> [DrumTerm]? {
        var result: [DrumTerm] = terms
        let modes: [Int] = level.slots[slot].modes
        if modeDial {
            var position: Int = 0
            for index in 0..<modes.count where modes[index] == terms[slot].mode { position = index }
            let next: Int = ((position + direction) % modes.count + modes.count) % modes.count
            result[slot] = DrumTerm(mode: modes[next], level: terms[slot].level)
            return result
        }
        let old: Int = terms[slot].level
        let new: Int = old + direction
        if new > level.limit || new < -level.limit { return nil }
        result[slot] = DrumTerm(mode: terms[slot].mode, level: new)
        var pump: Int = 0
        for term in result { pump += term.level < 0 ? -term.level : term.level }
        let raised: Bool = (new < 0 ? -new : new) > (old < 0 ? -old : old)
        if raised && pump > level.pump { return nil }
        return result
    }

    /// The boards reachable from the start by an independent breadth-first walk (adjustable slots ascending; mode +1,
    /// mode −1 for full slots; level +1, level −1), in visiting order, or nil when more than `limit` are reached.
    static func bruteBoards(_ level: Level, limit: Int) -> [[DrumTerm]]? {
        var start: [DrumTerm] = []
        for fountainSlot in level.slots { start.append(DrumTerm(mode: fountainSlot.mode, level: fountainSlot.level)) }
        var moves: [(slot: Int, modeDial: Bool, direction: Int)] = []
        for index in 0..<level.slots.count {
            let kind: SlotKind = level.slots[index].kind
            if kind == .fixed { continue }
            if kind == .full {
                moves.append((slot: index, modeDial: true, direction: 1))
                moves.append((slot: index, modeDial: true, direction: -1))
            }
            moves.append((slot: index, modeDial: false, direction: 1))
            moves.append((slot: index, modeDial: false, direction: -1))
        }
        var seen: Set<[DrumTerm]> = [start]
        var order: [[DrumTerm]] = [start]
        var head: Int = 0
        while head < order.count {
            let board: [DrumTerm] = order[head]
            head += 1
            for move in moves {
                guard let next = bruteStep(level, board, move.slot, move.modeDial, move.direction) else { continue }
                guard !seen.contains(next) else { continue }
                seen.insert(next)
                if seen.count > limit { return nil }
                order.append(next)
            }
        }
        return order
    }

    /// Whether constraint `constraint` (crown i, lid crowns + l, pump crowns + lids) is violated by the full `terms`.
    static func bruteViolated(_ level: Level, _ terms: [DrumTerm], _ constraint: Int) -> Bool {
        let heights: [Int] = bruteHeights(level, terms)
        let crowns: Int = level.crowns.count
        if constraint < crowns {
            let crown: FountainCrown = level.crowns[constraint]
            return heights[crown.ring] < crown.low || heights[crown.ring] > crown.high
        }
        if constraint < crowns + level.lids.count {
            let lid: FountainLid = level.lids[constraint - crowns]
            for ring in lid.first...lid.last where heights[ring] >= lid.ceiling { return true }
            return false
        }
        var pump: Int = 0
        for term in terms { pump += term.level < 0 ? -term.level : term.level }
        return pump > level.pump
    }

    // MARK: Heights

    @Test func heightsEqualThePlainTableLoop() throws {
        for rings in [8, 12, 16] {
            for mode in 1...5 {
                #expect(DrumModes.shape(rings: rings, mode: mode) == Self.row(rings, mode), "R \(rings) mode \(mode)")
                #expect(Self.row(rings, mode).count == rings + 1)
            }
        }
        let levels: [Level] = [try Fixtures.fxSmall(), try Fixtures.greedy(), try Fixtures.sixteen()]
        var checked: Int = 0
        for level in levels {
            for terms in Self.allSettings(level) {
                let heights: [Int] = Basin.heights(level, setting: FountainSetting(slots: terms))
                #expect(heights == Self.bruteHeights(level, terms), "\(level.id) at \(terms)")
                checked += 1
            }
        }
        #expect(checked == 75 + 147 + 245, "every setting of the three levels")
        let small: Level = try Fixtures.fxSmall()
        let shortSetting: FountainSetting = Self.setting([[1, 1]])
        #expect(Basin.heights(small, setting: shortSetting) == Array(repeating: 0, count: 9), "another length")
        let unknownMode: FountainSetting = Self.setting([[6, 1], [2, 0]])
        #expect(Basin.heights(small, setting: unknownMode) == Array(repeating: 0, count: 9), "a mode outside the table")
    }

    // MARK: Judgements

    @Test func everyReachableBoardJudgesLikeTheIndependentEvaluation() throws {
        let levels: [Level] = try Self.judgedLevels()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            guard let boards = Self.bruteBoards(level, limit: 4_096) else {
                Issue.record("\(level.id) has too many boards")
                continue
            }
            var rising: Int = 0
            for board in boards {
                let judgement: FountainJudgement = Basin.judge(level, setting: FountainSetting(slots: board))
                let expected: Brute = Self.brute(level, board)
                #expect(Self.kernel(level, judgement) == expected, "\(level.id) at \(board)")
                #expect(judgement.rises == (expected.reason == "-"))
                #expect(judgement.pumpUsed <= level.pump, "\(level.id): every reachable board is within the pump")
                if judgement.rises { rising += 1 }
            }
            if index < Fixtures.reachableCounts.count {
                #expect(boards.count == Fixtures.reachableCounts[index], "\(level.id) reachable boards")
                #expect(rising == Fixtures.risingCounts[index], "\(level.id) rising boards")
                let start: FountainJudgement = Basin.judge(level, setting: level.startSetting)
                #expect(start.reason == .crownUnmet(ring: Fixtures.startCrownRings[index]), "\(level.id) start")
            }
        }
    }

    /// One named board: a label, its level, the setting and the expected reason text.
    struct Board {
        let label: String
        let level: Level
        let pairs: [[Int]]
        let reason: String
    }

    /// The eleven named boards of the file header.
    static func boards() throws(E) -> [Board] {
        let small: Level = try Fixtures.fxSmall()
        let greedy: Level = try Fixtures.greedy()
        return [
            Board(label: "rises (R 8)", level: small, pairs: [[3, 1], [2, -1]], reason: "-"),
            Board(label: "a crown one unit short", level: try short(), pairs: [[3, 1], [2, -1]], reason: "crown.6"),
            Board(label: "every crown passed, a lid touched", level: try Fixtures.lidded(), pairs: [[1, 1]],
                  reason: "lid.0.2"),
            Board(label: "a negative level sinks the centre", level: small, pairs: [[1, -2], [2, 0]],
                  reason: "crown.0"),
            Board(label: "a fixed slot in a crown", level: try Fixtures.fixedJet(), pairs: [[1, 2], [4, 1], [2, -1]],
                  reason: "-"),
            Board(label: "a lid touched exactly at its ceiling", level: try ceiling(592), pairs: [[2, 1]],
                  reason: "lid.0.2"),
            Board(label: "one unit under the ceiling", level: try ceiling(593), pairs: [[2, 1]], reason: "-"),
            Board(label: "rises (R 12)", level: greedy, pairs: [[3, 2], [1, 1]], reason: "-"),
            Board(label: "the greedy fundamental", level: greedy, pairs: [[2, 0], [1, 3]], reason: "crown.6"),
            Board(label: "rises (R 16)", level: try Fixtures.sixteen(), pairs: [[2, -1], [4, 2], [5, -2]],
                  reason: "-"),
            Board(label: "the start", level: small, pairs: [[1, 0], [2, 0]], reason: "crown.3"),
        ]
    }

    @Test func namedBoardsMatchTheirFacts() throws {
        let list: [Board] = try Self.boards()
        #expect(list.count >= 8)
        var judged: [FountainJudgement] = []
        for board in list {
            let terms: FountainSetting = Self.setting(board.pairs)
            let judgement: FountainJudgement = Basin.judge(board.level, setting: terms)
            #expect(Self.reasonText(judgement.reason) == board.reason, "\(board.label)")
            #expect(Self.kernel(board.level, judgement) == Self.brute(board.level, terms.slots), "\(board.label)")
            #expect(judgement.heights.count == board.level.rings + 1)
            #expect(judgement.heights[board.level.rings] == 0, "\(board.label): the rim never moves")
            judged.append(judgement)
        }
        #expect(judged[0].heights == [0, -160, -458, -528, -193, 343, 658, 499, 0], "the fixture's rising profile")
        #expect(judged[0].crowns[1].height == -528 && judged[0].crowns[2].height == 658)
        #expect(judged[1].crowns[2] == FountainCrownState(crown: 2, height: 658, passed: false), "one unit short")
        #expect(judged[2].crowns[0].passed && judged[2].crowns[0].height == 1_024, "the only crown is passed")
        #expect(judged[2].lidContacts == [.lidContact(lid: 0, ring: 2), .lidContact(lid: 0, ring: 3)])
        #expect(judged[3].heights[0] == -2_048, "a sunken centre")
        #expect(judged[4].heights[0] == 2_048, "the fixed slot supplies the whole jet")
        #expect(judged[4].pumpUsed == 4, "the fixed slot draws from the pump")
        #expect(judged[5].heights[2] == 592 && judged[5].lidContacts == [.lidContact(lid: 0, ring: 2)])
        #expect(judged[6].lidContacts.isEmpty)
        #expect(judged[7].heights[6] == -44)
        #expect(judged[8].heights[6] == 2_058 && judged[8].pumpUsed == 3)
        #expect(judged[10].reason == .crownUnmet(ring: 3), "the jet crown is passed at the start")
        #expect(judged[10].crowns[0].passed && !judged[10].crowns[1].passed)
    }

    @Test func unreadableSettingsNeverRise() throws {
        let small: Level = try Fixtures.fxSmall()
        let unreadable: [FountainSetting] = [
            Self.setting([[3, 1]]), Self.setting([[3, 1], [2, -1], [1, 0]]), Self.setting([]),
            Self.setting([[6, 1], [2, -1]]), Self.setting([[3, 1], [0, -1]]),
        ]
        for value in unreadable {
            let judgement: FountainJudgement = Basin.judge(small, setting: value)
            #expect(!judgement.rises, "\(value)")
            #expect(judgement.reason == .crownUnmet(ring: 0), "\(value): the first crown")
            for state in judgement.crowns { #expect(!state.passed) }
            var partial: [DrumTerm?] = []
            for term in value.slots { partial.append(term) }
            #expect(Basin.firstViolation(small, assigned: partial)?.constraint == 0, "\(value)")
            let prefix: String = value.slots.count == 2 ? "Slot" : "No"
            #expect(Basin.describe(small, setting: value, slot: 0).hasPrefix(prefix), "\(value)")
        }
    }

    // MARK: Prefix form

    /// Every partial assignment of `level`: per slot nil or a term of its domain (slot 0 slowest).
    static func partials(_ level: Level) -> [[DrumTerm?]] {
        var options: [[DrumTerm?]] = []
        for index in 0..<level.slots.count {
            var choices: [DrumTerm?] = [nil]
            for term in bruteDomain(level, index) { choices.append(term) }
            options.append(choices)
        }
        var digits: [Int] = Array(repeating: 0, count: options.count)
        var result: [[DrumTerm?]] = []
        while true {
            var partial: [DrumTerm?] = []
            for index in 0..<options.count { partial.append(options[index][digits[index]]) }
            result.append(partial)
            var position: Int = options.count - 1
            while position >= 0 {
                digits[position] += 1
                if digits[position] < options[position].count { break }
                digits[position] = 0
                position -= 1
            }
            if position < 0 { return result }
        }
    }

    /// Every completion of `partial`: each nil slot over its domain (a fixed slot's domain is its one term).
    static func completions(_ level: Level, _ partial: [DrumTerm?]) -> [[DrumTerm]] {
        var result: [[DrumTerm]] = [[]]
        for index in 0..<level.slots.count {
            var choices: [DrumTerm] = []
            if let term = partial[index] { choices.append(term) } else { choices = bruteDomain(level, index) }
            var extended: [[DrumTerm]] = []
            for prefix in result {
                for choice in choices { extended.append(prefix + [choice]) }
            }
            result = extended
        }
        return result
    }

    @Test func prefixFormIsSoundAndExactOnEveryPartialAssignment() throws {
        let levels: [Level] = [try Fixtures.fxSmall(), try Fixtures.lidded(), try Fixtures.pumped(),
                               try Fixtures.greedy(), try Fixtures.fixedJet()]
        var pruned: Int = 0
        var exact: Int = 0
        for level in levels {
            let total: Int = level.crowns.count + level.lids.count + 1
            for partial in Self.partials(level) {
                let filled: [[DrumTerm]] = Self.completions(level, partial)
                var always: [Bool] = Array(repeating: true, count: total)
                for terms in filled {
                    for constraint in 0..<total where !Self.bruteViolated(level, terms, constraint) {
                        always[constraint] = false
                    }
                }
                var firstDecided: Int? = nil
                for constraint in 0..<total {
                    let decided: Bool = Basin.violates(level, assigned: partial, constraint: constraint)
                    if decided {
                        #expect(always[constraint], "\(level.id) \(partial): constraint \(constraint) is sound")
                        if firstDecided == nil { firstDecided = constraint }
                    }
                }
                let violation: FountainViolation? = Basin.firstViolation(level, assigned: partial)
                #expect(violation?.constraint == firstDecided, "\(level.id) \(partial): first of violates")
                if let found = violation {
                    let kind: FountainViolationKind
                    if found.constraint < level.crowns.count {
                        kind = .crown(ring: level.crowns[found.constraint].ring)
                    } else if found.constraint < level.crowns.count + level.lids.count {
                        kind = .lid(found.constraint - level.crowns.count)
                    } else {
                        kind = .pump
                    }
                    #expect(found.kind == kind, "\(level.id) \(partial): kind of \(found.constraint)")
                }
                let ranges: [ClosedRange<Int>] = Basin.bounds(level, assigned: partial)
                var inside: Bool = ranges.count == level.rings + 1
                for terms in filled {
                    let heights: [Int] = Self.bruteHeights(level, terms)
                    for ring in 0...level.rings where !ranges[ring].contains(heights[ring]) { inside = false }
                }
                #expect(inside, "\(level.id) \(partial): every completion lies within the bounds")
                if filled.count == 1 {
                    exact += 1
                    let terms: [DrumTerm] = filled[0]
                    for constraint in 0..<total {
                        #expect(Basin.violates(level, assigned: partial, constraint: constraint)
                                == Self.bruteViolated(level, terms, constraint), "\(level.id) \(partial): exact")
                    }
                    let heights: [Int] = Self.bruteHeights(level, terms)
                    var degenerate: Bool = true
                    for ring in 0...level.rings where ranges[ring] != heights[ring]...heights[ring] {
                        degenerate = false
                    }
                    #expect(degenerate, "\(level.id) \(terms): exact bounds")
                    let judged: Brute = Self.brute(level, terms)
                    var expected: String = "-"
                    if judged.reason.hasPrefix("crown.") {
                        expected = judged.reason
                    } else if judged.reason.hasPrefix("lid.") {
                        let parts: [Substring] = judged.reason.split(separator: ".")
                        expected = "lid.\(parts[1])"
                    } else if judged.pump > level.pump {
                        expected = "pump"
                    }
                    let found: String
                    switch violation?.kind {
                    case .none: found = "-"
                    case let .crown(ring)?: found = "crown.\(ring)"
                    case let .lid(lid)?: found = "lid.\(lid)"
                    case .pump?: found = "pump"
                    }
                    #expect(found == expected, "\(level.id) \(terms): the exact judgement's first violation")
                } else if violation != nil {
                    pruned += 1
                }
            }
        }
        #expect(pruned > 0, "some partial assignments are refuted before they are complete")
        #expect(exact == 75 + 10 + 25 + 147 + 2 * 98, "every full setting is judged exactly")
        let small: Level = try Fixtures.fxSmall()
        #expect(!Basin.violates(small, assigned: [nil, nil], constraint: -1), "an index outside the constraints")
        #expect(!Basin.violates(small, assigned: [nil, nil], constraint: 5))
    }

    // MARK: Domains and prefix assignment

    @Test func domainsAndPrefixAssignmentFollowTheSearchOrder() throws {
        let levels: [Level] = try Fixtures.fixtures()
        for level in levels {
            for index in 0..<level.slots.count {
                #expect(Basin.domain(level, slot: index) == Self.bruteDomain(level, index), "\(level.id) slot \(index)")
            }
            #expect(Basin.domain(level, slot: -1).isEmpty && Basin.domain(level, slot: level.slots.count).isEmpty)
        }
        let small: Level = try Fixtures.fxSmall()
        let first: [DrumTerm] = Basin.domain(small, slot: 0)
        #expect(first.count == 15 && first[0] == DrumTerm(mode: 1, level: -2), "mode 1 at level −L first")
        #expect(first[4] == DrumTerm(mode: 1, level: 2) && first[5] == DrumTerm(mode: 2, level: -2), "mode-major")
        let checkedLevels: [Level] = [small, try Fixtures.greedy(), try Fixtures.fixedJet()]
        var checked: Int = 0
        for level in checkedLevels {
            let adjustable: [Int] = level.adjustableSlots
            var prefixes: [[Int]] = [[]]
            var frontier: [[Int]] = [[]]
            for depth in 0..<adjustable.count {
                var next: [[Int]] = []
                for prefix in frontier {
                    for value in 0..<Self.bruteDomain(level, adjustable[depth]).count { next.append(prefix + [value]) }
                }
                prefixes += next
                frontier = next
            }
            for prefix in prefixes {
                var expected: [DrumTerm?] = []
                for index in 0..<level.slots.count {
                    let fountainSlot: FountainSlot = level.slots[index]
                    if fountainSlot.kind == .fixed {
                        expected.append(DrumTerm(mode: fountainSlot.mode, level: fountainSlot.level))
                    } else {
                        expected.append(nil)
                    }
                }
                for position in 0..<prefix.count {
                    expected[adjustable[position]] = Self.bruteDomain(level, adjustable[position])[prefix[position]]
                }
                #expect(Basin.assigned(level, prefix: prefix) == expected, "\(level.id) \(prefix)")
                checked += 1
            }
        }
        #expect(checked == (1 + 15 + 75) + (1 + 21 + 147) + (1 + 7 + 98), "every prefix of the three levels")
        #expect(Basin.assigned(small, prefix: [-1]) == [nil, nil], "a value outside its domain stays unknown")
        #expect(Basin.assigned(small, prefix: [15, 2]) == [nil, DrumTerm(mode: 2, level: 0)])
        let lowest: [DrumTerm?] = [DrumTerm(mode: 1, level: -2), DrumTerm(mode: 2, level: -2)]
        #expect(Basin.assigned(small, prefix: [0, 0, 9]) == lowest, "values beyond the adjustable slots are ignored")
    }

    // MARK: Text

    @Test func slotTextsNameKindModeLevelAndFewestDialSteps() throws {
        let small: Level = try Fixtures.fxSmall()
        let rising: FountainSetting = Self.setting([[3, 1], [2, -1]])
        #expect(Basin.describe(small, setting: rising, slot: 0)
                == "Slot 0, full, mode 3 of 1, 2, 3, level +1 within ±2; mode dial 1 step backward from its start")
        #expect(Basin.describe(small, setting: rising, slot: 1)
                == "Slot 1, amplitude, mode 2, level -1 within ±2; mode dial locked")
        #expect(Basin.describe(small, setting: small.startSetting, slot: 0)
                == "Slot 0, full, mode 1 of 1, 2, 3, level 0 within ±2; mode dial at its start")
        let jet: Level = try Fixtures.fixedJet()
        #expect(Basin.describe(jet, setting: jet.startSetting, slot: 0)
                == "Slot 0, fixed, mode 1, level +2; dials locked")
        #expect(Basin.describe(small, setting: Self.setting([[5, 0], [2, 0]]), slot: 0)
                == "Slot 0, full, mode 5 of 1, 2, 3, level 0 within ±2; mode dial off its list")
        #expect(Basin.describe(small, setting: rising, slot: 2) == "No slot 2")
        #expect(Basin.describe(small, setting: rising, slot: -1) == "No slot -1")
        #expect(Basin.describe(small, setting: Self.setting([[3, 1]]), slot: 0) == "No slot 0")
        let cases: [(level: Level, slot: Int)] = [
            (level: small, slot: 0), (level: try Fixtures.lidded(), slot: 0), (level: try Fixtures.greedy(), slot: 0),
            (level: try Fixtures.sixteen(), slot: 1),
        ]
        var checked: Int = 0
        for entry in cases {
            let level: Level = entry.level
            let fountainSlot: FountainSlot = level.slots[entry.slot]
            let count: Int = fountainSlot.modes.count
            var start: Int = 0
            for index in 0..<count where fountainSlot.modes[index] == fountainSlot.mode { start = index }
            var list: [String] = []
            for mode in fountainSlot.modes { list.append(String(mode)) }
            for index in 0..<count {
                let forward: Int = ((index - start) % count + count) % count
                let backward: Int = count - forward
                let shorter: Int = forward <= backward ? forward : backward
                #expect(shorter == RingTurns.distance(from: start, to: index, count: count), "\(level.id) \(index)")
                let way: String = forward <= backward ? "forward" : "backward"
                let noun: String = shorter == 1 ? "step" : "steps"
                let dial: String = shorter == 0 ? "at its start" : "\(shorter) \(noun) \(way) from its start"
                var value: Int = -level.limit
                while value <= level.limit {
                    var terms: [DrumTerm] = level.startSetting.slots
                    terms[entry.slot] = DrumTerm(mode: fountainSlot.modes[index], level: value)
                    let signed: String = value > 0 ? "+\(value)" : "\(value)"
                    let expected: String = "Slot \(entry.slot), full, mode \(fountainSlot.modes[index]) of "
                        + list.joined(separator: ", ") + ", level \(signed) within ±\(level.limit); mode dial \(dial)"
                    let text: String = Basin.describe(level, setting: FountainSetting(slots: terms), slot: entry.slot)
                    #expect(text == expected, "\(level.id)")
                    checked += 1
                    value += 1
                }
            }
        }
        #expect(checked == 3 * 5 + 2 * 5 + 3 * 7 + 5 * 7, "every mode and level of the four full slots")
    }

    @Test func crownTextsNameRingWindowAndHeight() throws {
        let small: Level = try Fixtures.fxSmall()
        #expect(Basin.describe(small, setting: small.startSetting, crown: 1)
                == "Crown 1, ring 3: needs -640 to -384; now 0; unmet")
        #expect(Basin.describe(small, setting: Self.setting([[3, 1], [2, -1]]), crown: 1)
                == "Crown 1, ring 3: needs -640 to -384; now -528; passed")
        #expect(Basin.describe(small, setting: small.startSetting, crown: 0)
                == "Crown 0, ring 0: needs -128 to 128; now 0; passed")
        #expect(Basin.describe(small, setting: small.startSetting, crown: 3) == "No crown 3")
        #expect(Basin.describe(small, setting: small.startSetting, crown: -1) == "No crown -1")
        let levels: [Level] = try Fixtures.fixtures()
        for level in levels {
            let judged: Brute = Self.brute(level, level.startSetting.slots)
            for index in 0..<level.crowns.count {
                let text: String = Basin.describe(level, setting: level.startSetting, crown: index)
                let crown: FountainCrown = level.crowns[index]
                #expect(text.hasPrefix("Crown \(index), ring \(crown.ring): needs \(crown.low) to \(crown.high); "),
                        "\(level.id) crown \(index)")
                #expect(text.contains("now \(judged.crowns[index][0]);"), "\(level.id) crown \(index) height")
                #expect(text.hasSuffix(judged.crowns[index][1] == 1 ? "passed" : "unmet"))
            }
        }
    }

    // MARK: Readout hash

    @Test func readoutHashIsPinnedAndHashesEveryRingJetOutward() throws {
        let small: Level = try Fixtures.fxSmall()
        let rising: [DrumTerm] = Self.setting([[3, 1], [2, -1]]).slots
        var bytes: [UInt8] = []
        for height in Self.bruteHeights(small, rising) {
            let word: Int = height < 0 ? height + 65_536 : height
            bytes.append(UInt8(word / 256))
            bytes.append(UInt8(word % 256))
        }
        #expect(bytes.count == 18)
        #expect(Array(bytes[0..<6]) == [0x00, 0x00, 0xFF, 0x60, 0xFE, 0x36], "0, −160, −458 big-endian")
        let hash: String = Basin.readoutHash(small, setting: FountainSetting(slots: rising))
        #expect(hash == StableHash.sha256Hex(bytes), "two bytes per ring, jet outward")
        #expect(hash.count == 64)
        #expect(Basin.readoutHash(small, setting: small.startSetting) != hash, "another setting, another hash")
        let sixteen: Level = try Fixtures.sixteen()
        var wide: [UInt8] = []
        for height in Self.bruteHeights(sixteen, sixteen.startSetting.slots) {
            let word: Int = height < 0 ? height + 65_536 : height
            wide.append(UInt8(word / 256))
            wide.append(UInt8(word % 256))
        }
        #expect(Basin.readoutHash(sixteen, setting: sixteen.startSetting) == StableHash.sha256Hex(wide), "R 16")
        if Self.pinnedRisingReadout == "RECORD" {
            print("BesselFountainBasinTests pin readout r03-g07-fx-small rising: \(hash)")
            Issue.record("readout hash of the r03-g07-fx-small rising board not pinned yet: \(hash)")
        } else {
            #expect(hash == Self.pinnedRisingReadout, "pinned readout hash")
        }
    }

    // MARK: Judgement digest

    /// The digest text of every reachable board, built from the independent walk and evaluation.
    static func bruteDigestText(_ level: Level) -> String {
        var text: String = ""
        for board in bruteBoards(level, limit: 4_096) ?? [] {
            let judged: Brute = brute(level, board)
            var terms: [String] = []
            for term in board { terms.append("\(term.mode).\(term.level)") }
            var heights: [String] = []
            for height in judged.heights { heights.append(String(height)) }
            var crowns: [String] = []
            for index in 0..<level.crowns.count {
                crowns.append("\(level.crowns[index].ring).\(judged.crowns[index][1])")
            }
            var contacts: [String] = []
            for contact in judged.contacts { contacts.append("\(contact[0]).\(contact[1])") }
            text += terms.joined(separator: ",") + "|" + heights.joined(separator: ",") + "|"
                + crowns.joined(separator: ",") + "|" + contacts.joined(separator: ";") + "|" + String(judged.pump)
                + "|" + judged.reason + "\n"
        }
        return text
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableBoard() throws {
        let small: Level = try Fixtures.fxSmall()
        #expect(Self.bruteBoards(small, limit: 4_096)?.count == 63, "63 reachable boards")
        let text: String = Self.bruteDigestText(small)
        #expect(text.hasPrefix("1.0,2.0|0,0,0,0,0,0,0,0,0|0.1,3.0,6.0||0|crown.3\n"
                               + "2.0,2.0|0,0,0,0,0,0,0,0,0|0.1,3.0,6.0||0|crown.3\n"), "the first two lines")
        var lines: Int = 0
        for byte in text.utf8 where byte == 0x0A { lines += 1 }
        #expect(lines == 63, "one line per board")
        let digest: String? = Basin.judgementDigest(small)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        #expect(Basin.judgementDigest(small) == digest, "repeatable")
        let value: String = digest ?? "nil"
        if Self.pinnedSmallDigest == "RECORD" {
            print("BesselFountainBasinTests pin digest r03-g07-fx-small: \(value)")
            Issue.record("judgement digest of r03-g07-fx-small not pinned yet: \(value)")
        } else {
            #expect(value == Self.pinnedSmallDigest, "pinned judgement digest")
        }
        let four: Level = try Fixtures.four()
        #expect(Basin.judgementDigest(four) == StableHash.sha256Hex(Array(Self.bruteDigestText(four).utf8)),
                "750 boards over a fixed slot and three adjustable slots")
        let lidded: Level = try Fixtures.lidded()
        #expect(Self.bruteDigestText(lidded).contains("|0.2;0.3|"), "lid contacts in the digest text")
        #expect(Basin.judgementDigest(lidded) == StableHash.sha256Hex(Array(Self.bruteDigestText(lidded).utf8)))
    }

    @Test func judgementDigestIsBoundedAt4096Boards() throws {
        #expect(Basin.digestLimit == 4_096)
        let rim: Level = try Fixtures.rim()
        #expect(Self.bruteBoards(rim, limit: 4_096)?.count == 2_180, "2,180 boards are reachable")
        let digest: String? = Basin.judgementDigest(rim)
        #expect(digest != nil, "defined under the limit")
        #expect(digest == StableHash.sha256Hex(Array(Self.bruteDigestText(rim).utf8)))
        let over: Level = try Self.big()
        #expect(Self.bruteBoards(over, limit: 4_096) == nil, "42,875 boards are reachable")
        #expect(Basin.judgementDigest(over) == nil, "no digest above the limit")
    }
}
