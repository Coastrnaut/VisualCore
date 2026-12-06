// BesselFountainCounterexampleTests — feature R03-G07-01 T-R03G0701-014 (agent D) (FR-R03G0701-007, -008, -009,
// -010; User Stories 3, 4 and 5; SC-R03G0701-006, -007; spec §Certified fixture, §Counterexamples 1–3; research D3,
// D5; contracts/bessel-fountain-core.md). The certified fixture and the three counterexamples, each checked twice: by
// the kernel (basin, play, puzzle, `PuzzleValidator`, `ProductSearch`, `RefutationChecker`) and by a plain-integer
// enumeration in this file that never calls the kernel (`PlainFountain`, over its own literal table rows):
//
// - h(k) = Σ level_i · D_R(mode_i, k) over every slot;
// - crown (k, low, high) is passed when low ≤ h(k) ≤ high; lid (first, last, ceiling) is touched when h(k) ≥ ceiling
//   at some ring first … last;
// - the reason is the first unmet crown in ring order, else the first touched lid in lid order, then ring order;
// - a setting lies within the pump when Σ |level| ≤ P.
//
// `r03-g07-fx-small`: R = 8, L = 2, pump 3; slot 0 full 1, 2, 3 at (1, 0); slot 1 amplitude mode 2 at 0; crowns
// (0, −128 … 128), (3, −640 … −384), (6, 512 … 768); lid (1 … 2, 256). Of 63 settings only slot 0 (3, +1), slot 1
// (2, −1) rises; the start is crownUnmet(ring 3); shortest 3.
// Counterexample 1: R = 8, L = 2, pump 2; one full slot 1, 2 at (1, 0); crown (0, 896 … 1,152); lid (2 … 3, 640).
// One level step passes the crown but touches the lid at ring 2 (934); of 10 settings only (2, +1) rises, 2 moves away.
// Counterexample 2: R = 8, L = 2, pump 2; amplitude slots mode 1 and mode 3 at 0; crowns (0, 1,920 … 2,176),
// (4, −128 … 128). None of the 13 settings rises; the prefix search refutes them all; commit fails `.impossible`.
// Counterexample 3: R = 12, L = 3, pump 3; slot 0 full 2, 3, 4 at (2, 0); slot 1 amplitude mode 1 at 0; crowns
// (0, 2,944 … 3,200), (6, −128 … 128). Slot 1 at 3 leaves 2,058 on ring 6 and spends the pump; of 75 settings only
// slot 0 (3, +2), slot 1 (1, +1) rises (ring 6 at −44); shortest 4.
// Explicit types, plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import BesselFountainCore

/// One slot's (mode, level) in plain integers.
fileprivate struct PlainTerm: Hashable {
    let mode: Int
    let level: Int
}

/// A crown in plain integers.
fileprivate struct PlainCrown {
    let ring: Int
    let low: Int
    let high: Int
}

/// A lid in plain integers.
fileprivate struct PlainLid {
    let first: Int
    let last: Int
    let ceiling: Int
}

/// A reason in plain integers: `lid` nil for an unmet crown on `ring`, else the touched lid's index.
fileprivate struct PlainReason: Equatable {
    let lid: Int?
    let ring: Int
}

/// A basin in plain integers, judged without the kernel (see the file header).
fileprivate struct PlainFountain {
    /// Mode → D_R(mode, 0 … R), literal rows of this file.
    let table: [Int: [Int]]
    let rings: Int
    let limit: Int
    let pump: Int
    /// The allowed modes of each slot (one mode for an amplitude slot).
    let modes: [[Int]]
    let crowns: [PlainCrown]
    let lids: [PlainLid]

    /// h(k) for k = 0 … R.
    func heights(_ terms: [PlainTerm]) -> [Int] {
        var result: [Int] = []
        for ring in 0...rings {
            var sum: Int = 0
            for term in terms {
                let row: [Int] = table[term.mode] ?? []
                sum += term.level * row[ring]
            }
            result.append(sum)
        }
        return result
    }

    /// Σ |level|.
    func pumpUsed(_ terms: [PlainTerm]) -> Int {
        var sum: Int = 0
        for term in terms { sum += abs(term.level) }
        return sum
    }

    /// Whether crown `index` is passed.
    func passes(crown index: Int, _ terms: [PlainTerm]) -> Bool {
        let crown: PlainCrown = crowns[index]
        let height: Int = heights(terms)[crown.ring]
        return crown.low <= height && height <= crown.high
    }

    /// The first unmet crown, else the first touched lid and ring; nil when the fountain rises.
    func reason(_ terms: [PlainTerm]) -> PlainReason? {
        let h: [Int] = heights(terms)
        for crown in crowns where h[crown.ring] < crown.low || h[crown.ring] > crown.high {
            return PlainReason(lid: nil, ring: crown.ring)
        }
        for index in 0..<lids.count {
            let lid: PlainLid = lids[index]
            for ring in lid.first...lid.last where h[ring] >= lid.ceiling {
                return PlainReason(lid: index, ring: ring)
            }
        }
        return nil
    }

    /// Slot `slot`'s choices, mode-major, then level −L … L.
    func choices(slot: Int) -> [PlainTerm] {
        var result: [PlainTerm] = []
        for mode in modes[slot] {
            for level in -limit...limit { result.append(PlainTerm(mode: mode, level: level)) }
        }
        return result
    }

    /// Every setting, slot 0 slowest, without the pump filter.
    func allSettings() -> [[PlainTerm]] {
        var result: [[PlainTerm]] = [[]]
        for slot in 0..<modes.count {
            var next: [[PlainTerm]] = []
            for prefix in result {
                for term in choices(slot: slot) { next.append(prefix + [term]) }
            }
            result = next
        }
        return result
    }

    /// Every setting within the pump, slot 0 slowest.
    func settings() -> [[PlainTerm]] {
        var result: [[PlainTerm]] = []
        for setting in allSettings() where pumpUsed(setting) <= pump { result.append(setting) }
        return result
    }

    /// The settings one dial step from `terms`: per slot, mode ±1 (wrapping, several modes only), then level ±1
    /// (within ±L); every one within the pump.
    func neighbours(_ terms: [PlainTerm]) -> [[PlainTerm]] {
        var result: [[PlainTerm]] = []
        for slot in 0..<terms.count {
            var candidates: [PlainTerm] = []
            let allowed: [Int] = modes[slot]
            if allowed.count > 1, let index = allowed.firstIndex(of: terms[slot].mode) {
                let count: Int = allowed.count
                candidates.append(PlainTerm(mode: allowed[(index + 1) % count], level: terms[slot].level))
                candidates.append(PlainTerm(mode: allowed[(index - 1 + count) % count], level: terms[slot].level))
            }
            for direction in [1, -1] where abs(terms[slot].level + direction) <= limit {
                candidates.append(PlainTerm(mode: terms[slot].mode, level: terms[slot].level + direction))
            }
            for candidate in candidates {
                var next: [PlainTerm] = terms
                next[slot] = candidate
                if pumpUsed(next) <= pump { result.append(next) }
            }
        }
        return result
    }

    /// The fewest dial steps from `start` to a rising setting, by breadth-first search; nil when none is reachable.
    func fewestMoves(from start: [PlainTerm]) -> Int? {
        var queue: [[PlainTerm]] = [start]
        var depths: [Int] = [0]
        var seen: Set<[PlainTerm]> = [start]
        var head: Int = 0
        while head < queue.count {
            let terms: [PlainTerm] = queue[head]
            let depth: Int = depths[head]
            head += 1
            if reason(terms) == nil { return depth }
            for next in neighbours(terms) where !seen.contains(next) {
                seen.insert(next)
                queue.append(next)
                depths.append(depth + 1)
            }
        }
        return nil
    }

    /// The kernel's form of a plain reason.
    static func fountainReason(_ reason: PlainReason?) -> FountainReason? {
        guard let reason else { return nil }
        if let lid = reason.lid { return .lidContact(lid: lid, ring: reason.ring) }
        return .crownUnmet(ring: reason.ring)
    }
}

/// The certified fixture and the three counterexamples (file header), each as a kernel level and a plain basin.
/// Internal so that later features may reuse the levels; members typed by the file's private types stay
/// `fileprivate`.
enum FountainCounterexampleFixture {
    /// D₈(n, 0 … 8) for modes 1 … 3 (spec §Certified fixture).
    static let rows8: [Int: [Int]] = [
        1: [1_024, 1_001, 934, 826, 686, 522, 346, 168, 0],
        2: [1_024, 906, 592, 188, -172, -382, -393, -237, 0],
        3: [1_024, 746, 134, -340, -365, -39, 265, 262, 0],
    ]
    /// D₁₂(n, 0 … 12) for modes 1 … 4: round(1,024 · J₀(j₀,ₙ k / 12)), half away from zero.
    static let rows12: [Int: [Int]] = [
        1: [1_024, 1_014, 983, 934, 866, 783, 686, 579, 464, 346, 227, 110, 0],
        2: [1_024, 971, 819, 592, 324, 57, -172, -333, -408, -393, -303, -162, 0],
        3: [1_024, 895, 557, 134, -224, -402, -365, -166, 84, 265, 301, 192, 0],
        4: [1_024, 791, 250, -248, -410, -211, 124, 304, 208, -52, -240, -207, 0],
    ]

    fileprivate static func kernelCrowns(_ crowns: [PlainCrown]) -> [FountainCrown] {
        var result: [FountainCrown] = []
        for crown in crowns { result.append(FountainCrown(ring: crown.ring, low: crown.low, high: crown.high)) }
        return result
    }

    fileprivate static func kernelLids(_ lids: [PlainLid]) -> [FountainLid] {
        var result: [FountainLid] = []
        for lid in lids { result.append(FountainLid(first: lid.first, last: lid.last, ceiling: lid.ceiling)) }
        return result
    }

    fileprivate static let smallCrowns: [PlainCrown] = [PlainCrown(ring: 0, low: -128, high: 128),
                                                        PlainCrown(ring: 3, low: -640, high: -384),
                                                        PlainCrown(ring: 6, low: 512, high: 768)]
    fileprivate static let smallLids: [PlainLid] = [PlainLid(first: 1, last: 2, ceiling: 256)]
    fileprivate static let firstCrowns: [PlainCrown] = [PlainCrown(ring: 0, low: 896, high: 1_152)]
    fileprivate static let firstLids: [PlainLid] = [PlainLid(first: 2, last: 3, ceiling: 640)]
    fileprivate static let secondCrowns: [PlainCrown] = [PlainCrown(ring: 0, low: 1_920, high: 2_176),
                                                         PlainCrown(ring: 4, low: -128, high: 128)]
    fileprivate static let thirdCrowns: [PlainCrown] = [PlainCrown(ring: 0, low: 2_944, high: 3_200),
                                                        PlainCrown(ring: 6, low: -128, high: 128)]

    /// `r03-g07-fx-small`.
    static func small() throws -> BesselFountainLevel {
        let slots: [FountainSlot] = [FountainSlot(kind: .full, modes: [1, 2, 3], mode: 1, level: 0),
                                     FountainSlot(kind: .amplitude, modes: [2], mode: 2, level: 0)]
        return try BesselFountainLevel(id: "r03-g07-fx-small", rings: 8, limit: 2, pump: 3, slots: slots,
                                       crowns: kernelCrowns(smallCrowns), lids: kernelLids(smallLids), budget: 6)
    }

    /// Counterexample 1 (a passed crown is not a risen fountain).
    static func first() throws -> BesselFountainLevel {
        let slots: [FountainSlot] = [FountainSlot(kind: .full, modes: [1, 2], mode: 1, level: 0)]
        return try BesselFountainLevel(id: "r03-g07-cx-lid", rings: 8, limit: 2, pump: 2, slots: slots,
                                       crowns: kernelCrowns(firstCrowns), lids: kernelLids(firstLids), budget: 6)
    }

    /// Counterexample 2 (the pump cannot raise the jet and level the waist), carrying `certifiedImpossible: true`.
    static func second() throws -> BesselFountainLevel {
        let slots: [FountainSlot] = [FountainSlot(kind: .amplitude, modes: [1], mode: 1, level: 0),
                                     FountainSlot(kind: .amplitude, modes: [3], mode: 3, level: 0)]
        return try BesselFountainLevel(id: "r03-g07-cx-pump", rings: 8, limit: 2, pump: 2, slots: slots,
                                       crowns: kernelCrowns(secondCrowns), lids: [], budget: 6,
                                       certifiedImpossible: true)
    }

    /// Counterexample 3 (the fundamental is not the tower).
    static func third() throws -> BesselFountainLevel {
        let slots: [FountainSlot] = [FountainSlot(kind: .full, modes: [2, 3, 4], mode: 2, level: 0),
                                     FountainSlot(kind: .amplitude, modes: [1], mode: 1, level: 0)]
        return try BesselFountainLevel(id: "r03-g07-cx-greedy", rings: 12, limit: 3, pump: 3, slots: slots,
                                       crowns: kernelCrowns(thirdCrowns), lids: [], budget: 10)
    }

    fileprivate static let smallPlain: PlainFountain = PlainFountain(table: rows8, rings: 8, limit: 2, pump: 3,
                                                                     modes: [[1, 2, 3], [2]], crowns: smallCrowns,
                                                                     lids: smallLids)
    fileprivate static let firstPlain: PlainFountain = PlainFountain(table: rows8, rings: 8, limit: 2, pump: 2,
                                                                     modes: [[1, 2]], crowns: firstCrowns,
                                                                     lids: firstLids)
    fileprivate static let secondPlain: PlainFountain = PlainFountain(table: rows8, rings: 8, limit: 2, pump: 2,
                                                                      modes: [[1], [3]], crowns: secondCrowns,
                                                                      lids: [])
    fileprivate static let thirdPlain: PlainFountain = PlainFountain(table: rows12, rings: 12, limit: 3, pump: 3,
                                                                     modes: [[2, 3, 4], [1]], crowns: thirdCrowns,
                                                                     lids: [])
}

@Suite struct BesselFountainCounterexampleTests {
    fileprivate typealias Fixture = FountainCounterexampleFixture
    typealias Basin = BesselFountainBasin
    typealias Puzzle = BesselFountainPuzzle

    /// The kernel setting of plain terms.
    fileprivate static func setting(_ terms: [PlainTerm]) -> FountainSetting {
        var slots: [DrumTerm] = []
        for term in terms { slots.append(DrumTerm(mode: term.mode, level: term.level)) }
        return FountainSetting(slots: slots)
    }

    /// The plain terms of a kernel setting.
    fileprivate static func plainTerms(_ setting: FountainSetting) -> [PlainTerm] {
        var result: [PlainTerm] = []
        for term in setting.slots { result.append(PlainTerm(mode: term.mode, level: term.level)) }
        return result
    }

    /// Every kernel setting within the pump, built from `BesselFountainBasin.domain` per slot, slot 0 slowest.
    static func kernelSettings(_ level: BesselFountainLevel) -> [FountainSetting] {
        var products: [[DrumTerm]] = [[]]
        for slot in 0..<level.slots.count {
            let domain: [DrumTerm] = Basin.domain(level, slot: slot)
            var next: [[DrumTerm]] = []
            for prefix in products {
                for term in domain { next.append(prefix + [term]) }
            }
            products = next
        }
        var result: [FountainSetting] = []
        for terms in products {
            var used: Int = 0
            for term in terms { used += abs(term.level) }
            if used <= level.pump { result.append(FountainSetting(slots: terms)) }
        }
        return result
    }

    /// The kernel's heights and reason agree with the plain basin on `terms`.
    fileprivate static func expectAgreement(_ level: BesselFountainLevel, _ plain: PlainFountain,
                                            terms: [PlainTerm]) {
        let kernelSetting: FountainSetting = Self.setting(terms)
        let expectedHeights: [Int] = plain.heights(terms)
        let expectedReason: FountainReason? = PlainFountain.fountainReason(plain.reason(terms))
        #expect(Basin.heights(level, setting: kernelSetting) == expectedHeights, "setting \(terms)")
        let judgement: FountainJudgement = Basin.judge(level, setting: kernelSetting)
        #expect(judgement.heights == expectedHeights, "setting \(terms)")
        #expect(judgement.reason == expectedReason, "setting \(terms)")
        #expect(judgement.rises == (expectedReason == nil), "setting \(terms)")
    }

    /// Enumerates the kernel and the plain basin side by side; returns the rising settings of each.
    fileprivate static func risingSettings(_ level: BesselFountainLevel,
                                           _ plain: PlainFountain) -> (kernel: [[PlainTerm]], plain: [[PlainTerm]]) {
        var kernelRising: [[PlainTerm]] = []
        var plainRising: [[PlainTerm]] = []
        let kernel: [FountainSetting] = Self.kernelSettings(level)
        let plainSettings: [[PlainTerm]] = plain.settings()
        #expect(kernel.count == plainSettings.count)
        for terms in plainSettings {
            Self.expectAgreement(level, plain, terms: terms)
            if plain.reason(terms) == nil { plainRising.append(terms) }
        }
        for kernelSetting in kernel where Basin.judge(level, setting: kernelSetting).rises {
            kernelRising.append(Self.plainTerms(kernelSetting))
        }
        return (kernelRising, plainRising)
    }

    /// A certification of `solution` from the level's start with uniqueness `.goal` and lengths 1 … `maxLength`.
    static func certify(_ level: BesselFountainLevel, solution: [FountainMove],
                        maxLength: Int) throws -> PuzzleCertificate {
        let puzzle: Puzzle = Puzzle(level: level)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: maxLength)
        let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: solution, uniqueness: .goal,
                                                                  budget: budget)
        return PuzzleValidator.certify(stored, rules: puzzle)
    }

    /// One dial step in play.
    static func step(_ play: inout BesselFountainPlay, slot: Int, dial: FountainDial, direction: Int,
                     tick: Int) -> Result<BesselFountainState, ActionRejected> {
        let control: String = BesselFountainAction.controlID(slot: slot, dial: dial)
        return play.apply(.step(slot: slot, dial: dial, direction: direction, control: control, tick: tick))
    }

    /// The status after a commit at the start of `level`.
    static func commitAtStart(_ level: BesselFountainLevel) -> FountainStatus {
        var play: BesselFountainPlay = BesselFountainPlay(level: level)
        _ = play.apply(.commit(control: "commit", tick: 1))
        return play.state.status
    }

    // MARK: - r03-g07-fx-small (SC-R03G0701-006)

    @Test func smallFixtureRisesAtExactlyOneOfSixtyThreeSettings() throws {
        let level: BesselFountainLevel = try Fixture.small()
        let plain: PlainFountain = Fixture.smallPlain
        #expect(plain.settings().count == 63)
        let rising: (kernel: [[PlainTerm]], plain: [[PlainTerm]]) = Self.risingSettings(level, plain)
        let expected: [[PlainTerm]] = [[PlainTerm(mode: 3, level: 1), PlainTerm(mode: 2, level: -1)]]
        #expect(rising.plain == expected)
        #expect(rising.kernel == expected)
        let heights: [Int] = plain.heights(expected[0])
        #expect(heights == [0, -160, -458, -528, -193, 343, 658, 499, 0])
        let judgement: FountainJudgement = Basin.judge(level, setting: Self.setting(expected[0]))
        #expect(judgement.rises)
        #expect(judgement.heights == heights)
    }

    @Test func smallFixtureStartIsCrownUnmetOnRingThree() throws {
        let level: BesselFountainLevel = try Fixture.small()
        let start: [PlainTerm] = [PlainTerm(mode: 1, level: 0), PlainTerm(mode: 2, level: 0)]
        #expect(level.startSetting == Self.setting(start))
        #expect(level.adjustableSlots == [0, 1])
        #expect(Fixture.smallPlain.reason(start) == PlainReason(lid: nil, ring: 3))
        #expect(Basin.judge(level, setting: level.startSetting).reason == .crownUnmet(ring: 3))
        #expect(Self.commitAtStart(level) == .blocked(.crownUnmet(ring: 3)))
    }

    @Test func smallFixtureFewestMovesIsThreeAndCertifies() throws {
        let level: BesselFountainLevel = try Fixture.small()
        let start: [PlainTerm] = [PlainTerm(mode: 1, level: 0), PlainTerm(mode: 2, level: 0)]
        #expect(Fixture.smallPlain.fewestMoves(from: start) == 3)
        let witness: [FountainMove] = [FountainMove(slot: 0, dial: .mode, direction: -1),
                                       FountainMove(slot: 0, dial: .level, direction: 1),
                                       FountainMove(slot: 1, dial: .level, direction: -1)]
        let certificate: PuzzleCertificate = try Self.certify(level, solution: witness, maxLength: 8)
        #expect(certificate.verdict == .valid)
        #expect(certificate.shortest == 3)
        #expect(certificate.solvedStates == 1)
    }

    @Test func smallFixtureRefusesANonRisingWitness() throws {
        let level: BesselFountainLevel = try Fixture.small()
        let witness: [FountainMove] = [FountainMove(slot: 0, dial: .mode, direction: -1),
                                       FountainMove(slot: 0, dial: .level, direction: 1)]
        let reached: [PlainTerm] = [PlainTerm(mode: 3, level: 1), PlainTerm(mode: 2, level: 0)]
        #expect(Fixture.smallPlain.reason(reached) != nil)
        let certificate: PuzzleCertificate = try Self.certify(level, solution: witness, maxLength: 8)
        #expect(certificate.verdict == .notSolved)
    }

    // MARK: - Counterexample 1: a passed crown is not a risen fountain

    @Test func firstCounterexampleLevelStepTouchesTheLid() throws {
        let level: BesselFountainLevel = try Fixture.first()
        let plain: PlainFountain = Fixture.firstPlain
        let stepped: [PlainTerm] = [PlainTerm(mode: 1, level: 1)]
        // Plain: the jet crown is passed (1,024), but rings 2 and 3 stand at 934 and 826, through the lid at 640.
        #expect(plain.passes(crown: 0, stepped))
        #expect(plain.heights(stepped)[2] == 934)
        #expect(plain.heights(stepped)[3] == 826)
        #expect(plain.reason(stepped) == PlainReason(lid: 0, ring: 2))
        var play: BesselFountainPlay = BesselFountainPlay(level: level)
        let result: Result<BesselFountainState, ActionRejected> = Self.step(&play, slot: 0, dial: .level,
                                                                             direction: 1, tick: 1)
        if case let .failure(rejected) = result { Issue.record("the level step was rejected: \(rejected.reason)") }
        #expect(play.state.setting == Self.setting(stepped))
        let judgement: FountainJudgement = play.judgement
        #expect(judgement.reason == .lidContact(lid: 0, ring: 2))
        #expect(judgement.heights.count == 9)
        if judgement.heights.count == 9 { #expect(judgement.heights[2] == 934) }
        #expect(!judgement.rises)
        _ = play.apply(.commit(control: "commit", tick: 2))
        #expect(play.state.status == .blocked(.lidContact(lid: 0, ring: 2)))
    }

    @Test func firstCounterexampleRisesOnlyAtModeTwoLevelOne() throws {
        let level: BesselFountainLevel = try Fixture.first()
        let plain: PlainFountain = Fixture.firstPlain
        #expect(plain.settings().count == 10)
        let rising: (kernel: [[PlainTerm]], plain: [[PlainTerm]]) = Self.risingSettings(level, plain)
        let expected: [[PlainTerm]] = [[PlainTerm(mode: 2, level: 1)]]
        #expect(rising.plain == expected)
        #expect(rising.kernel == expected)
        #expect(plain.fewestMoves(from: [PlainTerm(mode: 1, level: 0)]) == 2)
        let witness: [FountainMove] = [FountainMove(slot: 0, dial: .mode, direction: 1),
                                       FountainMove(slot: 0, dial: .level, direction: 1)]
        let certificate: PuzzleCertificate = try Self.certify(level, solution: witness, maxLength: 6)
        #expect(certificate.verdict == .valid)
        #expect(certificate.shortest == 2)
        #expect(certificate.solvedStates == 1)
    }

    // MARK: - Counterexample 2: impossibility certificate (SC-R03G0701-007)

    @Test func secondCounterexampleHasNoRisingSettingByEnumeration() throws {
        let level: BesselFountainLevel = try Fixture.second()
        let plain: PlainFountain = Fixture.secondPlain
        let settings: [[PlainTerm]] = plain.settings()
        #expect(settings.count == 13)
        var jetReached: [[Int]] = []
        for terms in settings {
            #expect(plain.reason(terms) != nil, "setting \(terms)")
            if plain.passes(crown: 0, terms) {
                jetReached.append([terms[0].level, terms[1].level, plain.heights(terms)[4]])
            }
        }
        // Plain: only levels (0, 2), (1, 1) and (2, 0) reach the jet (2,048); ring 4 then misses −128 … 128.
        #expect(jetReached == [[0, 2, -730], [1, 1, 321], [2, 0, 1_372]])
        let rising: (kernel: [[PlainTerm]], plain: [[PlainTerm]]) = Self.risingSettings(level, plain)
        #expect(rising.plain.isEmpty)
        #expect(rising.kernel.isEmpty)
    }

    @Test func secondCounterexampleProductSearchRefutesEverySetting() throws {
        let level: BesselFountainLevel = try Fixture.second()
        let plain: PlainFountain = Fixture.secondPlain
        #expect(level.adjustableSlots == [0, 1])
        var sizes: [Int] = []
        for slot in level.adjustableSlots { sizes.append(Basin.domain(level, slot: slot).count) }
        #expect(sizes == [5, 5])
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 1_000, keepLimit: 100,
            violated: { (prefix: [Int]) -> Int? in
                let assigned: [DrumTerm?] = Basin.assigned(level, prefix: prefix)
                let violation: FountainViolation? = Basin.firstViolation(level, assigned: assigned)
                return violation?.constraint
            },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == 0)
        #expect(found.isEmpty)
        guard let refutation = outcome.refutation else {
            Issue.record("the search kept no refutation")
            return
        }
        #expect(refutation.solutions.isEmpty)
        // Plain soundness: every completion of a dead end's prefix violates its constraint (crown i → i, the pump →
        // crowns + lids = 2), over the plain domains, mode-major then level −L … L.
        let pumpConstraint: Int = plain.crowns.count + plain.lids.count
        var deadEnds: Int = 0
        for entry in refutation.entries {
            guard case let .deadEnd(prefix, constraint) = entry else {
                Issue.record("a solution entry in an impossible basin")
                continue
            }
            deadEnds += 1
            for setting in plain.allSettings() {
                var matches: Bool = true
                for index in 0..<prefix.count where plain.choices(slot: index)[prefix[index]] != setting[index] {
                    matches = false
                }
                if !matches { continue }
                if constraint == pumpConstraint {
                    #expect(plain.pumpUsed(setting) > plain.pump, "prefix \(prefix)")
                } else {
                    #expect(constraint >= 0 && constraint < plain.crowns.count, "prefix \(prefix)")
                    if constraint >= 0 && constraint < plain.crowns.count {
                        #expect(!plain.passes(crown: constraint, setting), "prefix \(prefix)")
                    }
                }
            }
        }
        #expect(deadEnds == refutation.entries.count)
        #expect(deadEnds > 0)
        let solutions: Int = try RefutationChecker.verify(
            refutation,
            violates: { (prefix: [Int], constraint: Int) -> Bool in
                let assigned: [DrumTerm?] = Basin.assigned(level, prefix: prefix)
                return Basin.violates(level, assigned: assigned, constraint: constraint)
            },
            solves: { (setting: [Int]) -> Bool in
                let assigned: [DrumTerm?] = Basin.assigned(level, prefix: setting)
                var terms: [DrumTerm] = []
                for slotTerm in assigned {
                    guard let known = slotTerm else { return false }
                    terms.append(known)
                }
                if Basin.firstViolation(level, assigned: assigned) != nil { return false }
                return Basin.judge(level, setting: FountainSetting(slots: terms)).rises
            })
        #expect(solutions == 0)
    }

    @Test func secondCounterexampleCommitFailsImpossible() throws {
        let level: BesselFountainLevel = try Fixture.second()
        #expect(level.certifiedImpossible)
        #expect(Self.commitAtStart(level) == .failed(.impossible))
        let status: FountainStatus = BesselFountainPlay.committedStatus(level: level, setting: level.startSetting,
                                                                        movesSpent: 0)
        #expect(status == .failed(.impossible))
    }

    // MARK: - Counterexample 3: the fundamental is not the tower

    @Test func thirdCounterexampleGreedyTowerSpendsThePump() throws {
        let level: BesselFountainLevel = try Fixture.third()
        let plain: PlainFountain = Fixture.thirdPlain
        let tower: [PlainTerm] = [PlainTerm(mode: 2, level: 0), PlainTerm(mode: 1, level: 3)]
        // Plain: the jet stands at 3,072 (passed), ring 6 at 3 · 686 = 2,058, and the pump of 3 is spent.
        #expect(plain.heights(tower)[0] == 3_072)
        #expect(plain.heights(tower)[6] == 2_058)
        #expect(plain.pumpUsed(tower) == plain.pump)
        #expect(plain.reason(tower) == PlainReason(lid: nil, ring: 6))
        var play: BesselFountainPlay = BesselFountainPlay(level: level)
        for tick in 1...3 {
            let result: Result<BesselFountainState, ActionRejected> = Self.step(&play, slot: 1, dial: .level,
                                                                                 direction: 1, tick: tick)
            if case let .failure(rejected) = result { Issue.record("step \(tick) rejected: \(rejected.reason)") }
        }
        #expect(play.state.setting == Self.setting(tower))
        let judgement: FountainJudgement = play.judgement
        #expect(judgement.reason == .crownUnmet(ring: 6))
        #expect(judgement.heights.count == 13)
        if judgement.heights.count == 13 { #expect(judgement.heights[6] == 2_058) }
        // Every raising step of slot 0's level (either sign raises |level|) overruns the pump.
        var tick: Int = 4
        for direction in [1, -1] {
            let before: BesselFountainState = play.state
            let result: Result<BesselFountainState, ActionRejected> = Self.step(&play, slot: 0, dial: .level,
                                                                                 direction: direction, tick: tick)
            tick += 1
            guard case let .failure(rejected) = result else {
                Issue.record("slot 0 level \(direction) was accepted over the pump")
                continue
            }
            #expect(rejected.reason == .pumpOverrun)
            #expect(rejected.cue == .flashPump)
            #expect(play.state == before)
        }
        let puzzle: Puzzle = Puzzle(level: level)
        #expect(puzzle.apply(FountainMove(slot: 0, dial: .level, direction: 1), to: Self.setting(tower)) == nil)
        _ = play.apply(.commit(control: "commit", tick: tick))
        #expect(play.state.status == .blocked(.crownUnmet(ring: 6)))
    }

    @Test func thirdCounterexampleRisesUniquelyAndCertifies() throws {
        let level: BesselFountainLevel = try Fixture.third()
        let plain: PlainFountain = Fixture.thirdPlain
        #expect(plain.settings().count == 75)
        let rising: (kernel: [[PlainTerm]], plain: [[PlainTerm]]) = Self.risingSettings(level, plain)
        let expected: [[PlainTerm]] = [[PlainTerm(mode: 3, level: 2), PlainTerm(mode: 1, level: 1)]]
        #expect(rising.plain == expected)
        #expect(rising.kernel == expected)
        #expect(plain.heights(expected[0])[6] == -44)
        // Mode 4 at level +2 in place of mode 3 stands at 934 on ring 6 and fails.
        let fourth: [PlainTerm] = [PlainTerm(mode: 4, level: 2), PlainTerm(mode: 1, level: 1)]
        #expect(plain.heights(fourth)[6] == 934)
        #expect(plain.reason(fourth) == PlainReason(lid: nil, ring: 6))
        let start: [PlainTerm] = [PlainTerm(mode: 2, level: 0), PlainTerm(mode: 1, level: 0)]
        #expect(plain.fewestMoves(from: start) == 4)
        let witness: [FountainMove] = [FountainMove(slot: 0, dial: .mode, direction: 1),
                                       FountainMove(slot: 0, dial: .level, direction: 1),
                                       FountainMove(slot: 0, dial: .level, direction: 1),
                                       FountainMove(slot: 1, dial: .level, direction: 1)]
        let certificate: PuzzleCertificate = try Self.certify(level, solution: witness, maxLength: 10)
        #expect(certificate.verdict == .valid)
        #expect(certificate.shortest == 4)
        #expect(certificate.solvedStates == 1)
    }
}
