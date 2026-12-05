// GradientLocksmithCounterexampleTests — feature R03-G06-01 T-R03G0601-015 (agent E) (FR-R03G0601-006, -007, -009,
// -010; User Stories 3 and 5; SC-R03G0601-006, -007; spec §Certified fixture, §Counterexamples 1–3; research D6,
// D7; contracts/gradient-locksmith-core.md). The certified fixture and the three counterexamples, each checked twice:
// by the kernel (judge, play, puzzle, `PuzzleValidator`, `ProductSearch`, `RefutationChecker`) and by a plain-integer
// enumeration in this file that never calls the kernel (`PlainLock`):
//
// - shown hue of wheel w at spoke p = hues[w][((p − r_w) % S + S) % S];
// - a pin (s, p, δ) holds when (inner + δ) % 12 == outer, inner on wheel s and outer on wheel s + 1 at spoke p;
// - an unpinned seam place (s, p) conflicts when both wheels show one hue there;
// - the reason is the first unmet pin in pin order, else the first conflict, seam-major then spoke.
//
// `r03-g06-fx-small`: S = 4; wheel 0 fixed 0, 3, 6, 9; wheel 1 free 7, 5, 3, 6; wheel 2 free 11, 8, 3, 1; pins
// (0, 0, 6), (1, 2, 6); budget 6. Of 16 settings only (0, 1, 2) opens; the start is pinUnmet(0, 0); shortest 3.
// Counterexample 1: S = 6; wheel 0 fixed 0, 2, 4, 6, 8, 10; wheel 1 free 1, 6, 2, 6, 7, 8; pin (0, 0, 6). Offset 5
// lights the pin but conflicts at spokes 1 and 4 (reason conflict(0, 1)); offset 3 alone opens, 3 moves away.
// Counterexample 2: S = 4; wheel 0 fixed 0, 3, 6, 9; wheel 1 free 5, 1, 7, 10; wheel 2 free 2, 4, 8, 11; pins
// (0, 0, 1), (0, 1, 2). The prefix search refutes wheel 1's offsets 0, 1, 2 on pin 0 and offset 3 on pin 1: four dead
// ends tile all 16 settings, no solution; with certifiedImpossible a commit fails with `.impossible`.
// Counterexample 3: S = 6; wheel 0 fixed 0, 2, 4, 6, 8, 10; wheel 1 free 10, 6, 9, 10, 0, 9; wheel 2 free 0, 1, 11, 8,
// 2, 10; wheel 3 geared on wheel 1 with sign −1, 4, 0, 11, 3, 5, 9; pins (0, 0, 10), (1, 2, 2), (2, 4, 10). Wheel 3
// follows at (−r_1) mod 6; of the 36 reachable settings only r_1 = 3, r_2 = 0 (wheel 3 at 3) opens; shortest 3.
// Explicit types, plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GradientLocksmithCore

/// A lock in plain integers, judged without the kernel (see the file header).
fileprivate struct PlainLock {
    /// One pin: seam, spoke, δ.
    struct Pin {
        let seam: Int
        let spoke: Int
        let delta: Int
    }

    /// A reason in plain integers: `pin` true for an unmet pin, false for a conflict.
    struct Reason: Equatable {
        let pin: Bool
        let seam: Int
        let spoke: Int
    }

    let sectors: Int
    let hues: [[Int]]
    let pins: [Pin]

    /// hues[w][((p − r) % S + S) % S].
    func shown(wheel: Int, spoke: Int, offsets: [Int]) -> Int {
        let s: Int = sectors
        let index: Int = ((spoke - offsets[wheel]) % s + s) % s
        return hues[wheel][index]
    }

    /// Whether pin `index` holds: (inner + δ) % 12 == outer.
    func holds(pin index: Int, offsets: [Int]) -> Bool {
        let pin: Pin = pins[index]
        let inner: Int = shown(wheel: pin.seam, spoke: pin.spoke, offsets: offsets)
        let outer: Int = shown(wheel: pin.seam + 1, spoke: pin.spoke, offsets: offsets)
        return (inner + pin.delta) % 12 == outer
    }

    /// Whether seam place (seam, spoke) carries a pin.
    func isPinned(seam: Int, spoke: Int) -> Bool {
        for pin in pins where pin.seam == seam && pin.spoke == spoke { return true }
        return false
    }

    /// Every conflict, seam-major then spoke.
    func conflicts(offsets: [Int]) -> [Reason] {
        var result: [Reason] = []
        for seam in 0..<(hues.count - 1) {
            for spoke in 0..<sectors where !isPinned(seam: seam, spoke: spoke) {
                let inner: Int = shown(wheel: seam, spoke: spoke, offsets: offsets)
                let outer: Int = shown(wheel: seam + 1, spoke: spoke, offsets: offsets)
                if inner == outer { result.append(Reason(pin: false, seam: seam, spoke: spoke)) }
            }
        }
        return result
    }

    /// The first unmet pin in pin order, else the first conflict; nil when the lock opens.
    func reason(offsets: [Int]) -> Reason? {
        for index in 0..<pins.count where !holds(pin: index, offsets: offsets) {
            return Reason(pin: true, seam: pins[index].seam, spoke: pins[index].spoke)
        }
        return conflicts(offsets: offsets).first
    }

    /// The kernel's form of a plain reason.
    static func lockReason(_ reason: Reason?) -> LockReason? {
        guard let reason else { return nil }
        if reason.pin { return .pinUnmet(seam: reason.seam, spoke: reason.spoke) }
        return .conflict(seam: reason.seam, spoke: reason.spoke)
    }
}

/// The certified fixture and the three counterexamples (file header), each as a kernel level and a plain lock.
/// Internal so that the solver and replay tests of R03-G06-02 reuse the levels; members typed by the file's private
/// `PlainLock` stay `fileprivate`.
enum CounterexampleFixture {
    /// Hues from plain integers 0 … 11.
    static func steps(_ values: [Int]) -> [HueStep] {
        var result: [HueStep] = []
        for value in values { result.append(HueStep(wrapping: value)) }
        return result
    }

    static func fixed(_ hues: [Int]) -> LockWheel {
        LockWheel(hues: steps(hues), kind: .fixed, driver: nil, sign: nil, start: 0)
    }

    static func free(_ hues: [Int]) -> LockWheel {
        LockWheel(hues: steps(hues), kind: .free, driver: nil, sign: nil, start: 0)
    }

    static func geared(_ hues: [Int], driver: Int, sign: Int) -> LockWheel {
        LockWheel(hues: steps(hues), kind: .geared, driver: driver, sign: sign, start: 0)
    }

    static let smallHues: [[Int]] = [[0, 3, 6, 9], [7, 5, 3, 6], [11, 8, 3, 1]]
    fileprivate static let smallPins: [PlainLock.Pin] = [PlainLock.Pin(seam: 0, spoke: 0, delta: 6),
                                             PlainLock.Pin(seam: 1, spoke: 2, delta: 6)]
    static let firstHues: [[Int]] = [[0, 2, 4, 6, 8, 10], [1, 6, 2, 6, 7, 8]]
    fileprivate static let firstPins: [PlainLock.Pin] = [PlainLock.Pin(seam: 0, spoke: 0, delta: 6)]
    static let secondHues: [[Int]] = [[0, 3, 6, 9], [5, 1, 7, 10], [2, 4, 8, 11]]
    fileprivate static let secondPins: [PlainLock.Pin] = [PlainLock.Pin(seam: 0, spoke: 0, delta: 1),
                                              PlainLock.Pin(seam: 0, spoke: 1, delta: 2)]
    static let thirdHues: [[Int]] = [[0, 2, 4, 6, 8, 10], [10, 6, 9, 10, 0, 9], [0, 1, 11, 8, 2, 10],
                                     [4, 0, 11, 3, 5, 9]]
    fileprivate static let thirdPins: [PlainLock.Pin] = [PlainLock.Pin(seam: 0, spoke: 0, delta: 10),
                                             PlainLock.Pin(seam: 1, spoke: 2, delta: 2),
                                             PlainLock.Pin(seam: 2, spoke: 4, delta: 10)]

    fileprivate static func lockPins(_ pins: [PlainLock.Pin]) -> [LockPin] {
        var result: [LockPin] = []
        for pin in pins { result.append(LockPin(seam: pin.seam, spoke: pin.spoke, delta: pin.delta)) }
        return result
    }

    /// `r03-g06-fx-small`.
    static func small() throws -> GradientLocksmithLevel {
        let wheels: [LockWheel] = [fixed(smallHues[0]), free(smallHues[1]), free(smallHues[2])]
        return try GradientLocksmithLevel(id: "r03-g06-fx-small", sectors: 4, wheels: wheels,
                                          pins: lockPins(smallPins), budget: 6)
    }

    /// Counterexample 1 (lit pins are not an open lock).
    static func first() throws -> GradientLocksmithLevel {
        let wheels: [LockWheel] = [fixed(firstHues[0]), free(firstHues[1])]
        return try GradientLocksmithLevel(id: "r03-g06-cx-exclusion", sectors: 6, wheels: wheels,
                                          pins: lockPins(firstPins), budget: 6)
    }

    /// Counterexample 2 (handedness), carrying `certifiedImpossible: true`.
    static func second() throws -> GradientLocksmithLevel {
        let wheels: [LockWheel] = [fixed(secondHues[0]), free(secondHues[1]), free(secondHues[2])]
        return try GradientLocksmithLevel(id: "r03-g06-cx-handedness", sectors: 4, wheels: wheels,
                                          pins: lockPins(secondPins), budget: 6, certifiedImpossible: true)
    }

    /// Counterexample 3 (the gear defeats the greedy order).
    static func third() throws -> GradientLocksmithLevel {
        let wheels: [LockWheel] = [fixed(thirdHues[0]), free(thirdHues[1]), free(thirdHues[2]),
                                   geared(thirdHues[3], driver: 1, sign: -1)]
        return try GradientLocksmithLevel(id: "r03-g06-cx-gear", sectors: 6, wheels: wheels,
                                          pins: lockPins(thirdPins), budget: 6)
    }

    fileprivate static let smallPlain: PlainLock = PlainLock(sectors: 4, hues: smallHues, pins: smallPins)
    fileprivate static let firstPlain: PlainLock = PlainLock(sectors: 6, hues: firstHues, pins: firstPins)
    fileprivate static let secondPlain: PlainLock = PlainLock(sectors: 4, hues: secondHues, pins: secondPins)
    fileprivate static let thirdPlain: PlainLock = PlainLock(sectors: 6, hues: thirdHues, pins: thirdPins)
}

@Suite struct GradientLocksmithCounterexampleTests {
    fileprivate typealias Fixture = CounterexampleFixture
    typealias Lock = GradientLocksmithLock
    typealias Puzzle = GradientLocksmithPuzzle

    /// Every setting of two free wheels 1 and 2 (wheel 0 at 0), S × S of them, wheel 1 slower.
    static func settingsOfTwoFreeWheels(sectors: Int) -> [[Int]] {
        var result: [[Int]] = []
        for first in 0..<sectors {
            for second in 0..<sectors { result.append([0, first, second]) }
        }
        return result
    }

    /// A certification of `solution` from the level's start with uniqueness `.goal` and lengths 1 … 6.
    static func certify(_ level: GradientLocksmithLevel, solution: [LockMove]) throws -> PuzzleCertificate {
        let puzzle: Puzzle = Puzzle(level: level)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 6)
        let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: solution, uniqueness: .goal,
                                                                  budget: budget)
        return PuzzleValidator.certify(stored, rules: puzzle)
    }

    /// The kernel's judgement agrees with the plain enumeration on `offsets`, pin states and conflicts included.
    fileprivate static func expectAgreement(_ level: GradientLocksmithLevel, _ plain: PlainLock, offsets: [Int]) {
        let judgement: LockJudgement = Lock.judge(level, offsets: LockOffsets(wheels: offsets))
        let expected: LockReason? = PlainLock.lockReason(plain.reason(offsets: offsets))
        #expect(judgement.reason == expected, "offsets \(offsets)")
        #expect(judgement.isOpen == (expected == nil), "offsets \(offsets)")
        #expect(judgement.pins.count == plain.pins.count)
        for index in 0..<min(judgement.pins.count, plain.pins.count) {
            #expect(judgement.pins[index].holds == plain.holds(pin: index, offsets: offsets), "pin \(index)")
        }
        var conflicts: [LockReason] = []
        for reason in plain.conflicts(offsets: offsets) {
            if let lockReason = PlainLock.lockReason(reason) { conflicts.append(lockReason) }
        }
        #expect(judgement.conflicts == conflicts, "offsets \(offsets)")
        for wheel in 0..<plain.hues.count {
            for spoke in 0..<plain.sectors {
                let shown: HueStep = Lock.shown(level, offsets: LockOffsets(wheels: offsets), wheel: wheel,
                                                spoke: spoke)
                #expect(shown.rawValue == plain.shown(wheel: wheel, spoke: spoke, offsets: offsets))
            }
        }
    }

    /// The status after a commit at the start of `level`.
    static func commitAtStart(_ level: GradientLocksmithLevel) -> LockStatus {
        var play: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
        _ = play.apply(.commit(control: "commit", tick: 1))
        return play.state.status
    }

    // MARK: - r03-g06-fx-small (SC-R03G0601-006)

    @Test func smallFixtureOpensAtExactlyOneOfSixteenSettings() throws {
        let level: GradientLocksmithLevel = try Fixture.small()
        let plain: PlainLock = Fixture.smallPlain
        var kernelOpen: [[Int]] = []
        var plainOpen: [[Int]] = []
        let settings: [[Int]] = Self.settingsOfTwoFreeWheels(sectors: 4)
        #expect(settings.count == 16)
        for offsets in settings {
            Self.expectAgreement(level, plain, offsets: offsets)
            if Lock.judge(level, offsets: LockOffsets(wheels: offsets)).isOpen { kernelOpen.append(offsets) }
            if plain.reason(offsets: offsets) == nil { plainOpen.append(offsets) }
        }
        #expect(plainOpen == [[0, 1, 2]])
        #expect(kernelOpen == [[0, 1, 2]])
        var wheelOne: [Int] = []
        var wheelTwo: [Int] = []
        for spoke in 0..<4 {
            wheelOne.append(plain.shown(wheel: 1, spoke: spoke, offsets: [0, 1, 2]))
            wheelTwo.append(plain.shown(wheel: 2, spoke: spoke, offsets: [0, 1, 2]))
        }
        #expect(wheelOne == [6, 7, 5, 3])
        #expect(wheelTwo == [3, 1, 11, 8])
    }

    @Test func smallFixtureStartIsPinUnmetOnSeamZeroSpokeZero() throws {
        let level: GradientLocksmithLevel = try Fixture.small()
        #expect(level.startOffsets == LockOffsets(wheels: [0, 0, 0]))
        #expect(level.freeWheels == [1, 2])
        let reason: PlainLock.Reason? = Fixture.smallPlain.reason(offsets: [0, 0, 0])
        #expect(reason == PlainLock.Reason(pin: true, seam: 0, spoke: 0))
        let judgement: LockJudgement = Lock.judge(level, offsets: level.startOffsets)
        #expect(judgement.reason == .pinUnmet(seam: 0, spoke: 0))
        #expect(Self.commitAtStart(level) == .blocked(.pinUnmet(seam: 0, spoke: 0)))
    }

    @Test func smallFixtureCertifiesWithShortestThree() throws {
        let level: GradientLocksmithLevel = try Fixture.small()
        let witness: [LockMove] = [LockMove(wheel: 1, direction: 1), LockMove(wheel: 2, direction: 1),
                                   LockMove(wheel: 2, direction: 1)]
        let certificate: PuzzleCertificate = try Self.certify(level, solution: witness)
        #expect(certificate.verdict == .valid)
        #expect(certificate.shortest == 3)
        #expect(certificate.solvedStates == 1)
        // Plain: the shortest-way turns to (1, 2) from (0, 0) on S = 4 are 1 + 2.
        let plainDistance: Int = min(1, 4 - 1) + min(2, 4 - 2)
        #expect(plainDistance == 3)
    }

    @Test func smallFixtureRefusesANonOpeningWitness() throws {
        let level: GradientLocksmithLevel = try Fixture.small()
        let witness: [LockMove] = [LockMove(wheel: 1, direction: 1), LockMove(wheel: 2, direction: 1)]
        #expect(Fixture.smallPlain.reason(offsets: [0, 1, 1]) != nil)
        let certificate: PuzzleCertificate = try Self.certify(level, solution: witness)
        #expect(certificate.verdict == .notSolved)
    }

    // MARK: - Counterexample 1: lit pins are not an open lock

    @Test func firstCounterexampleLitPinStillConflicts() throws {
        let level: GradientLocksmithLevel = try Fixture.first()
        let plain: PlainLock = Fixture.firstPlain
        // Plain: offset 5 lights the pin and shows hue 2 at spoke 1 and hue 8 at spoke 4 on both sides.
        #expect(plain.holds(pin: 0, offsets: [0, 5]))
        #expect(plain.conflicts(offsets: [0, 5]) == [PlainLock.Reason(pin: false, seam: 0, spoke: 1),
                                                     PlainLock.Reason(pin: false, seam: 0, spoke: 4)])
        let judgement: LockJudgement = Lock.judge(level, offsets: LockOffsets(wheels: [0, 5]))
        #expect(judgement.pins.count == 1)
        #expect(judgement.pins.first?.holds == true)
        #expect(judgement.pins.first?.outer.rawValue == 6)
        #expect(judgement.reason == .conflict(seam: 0, spoke: 1))
        #expect(judgement.conflicts == [.conflict(seam: 0, spoke: 1), .conflict(seam: 0, spoke: 4)])
        // In play: one turn by −1, then a commit, is blocked by the conflict.
        var play: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
        let turn: GradientLocksmithAction = .turn(wheel: 1, direction: -1,
                                                  control: GradientLocksmithAction.controlID(wheel: 1), tick: 1)
        _ = play.apply(turn)
        #expect(play.state.offsets == LockOffsets(wheels: [0, 5]))
        _ = play.apply(.commit(control: "commit", tick: 2))
        #expect(play.state.status == .blocked(.conflict(seam: 0, spoke: 1)))
    }

    @Test func firstCounterexampleOpensOnlyAtOffsetThree() throws {
        let level: GradientLocksmithLevel = try Fixture.first()
        let plain: PlainLock = Fixture.firstPlain
        var kernelOpen: [Int] = []
        var plainOpen: [Int] = []
        for offset in 0..<6 {
            Self.expectAgreement(level, plain, offsets: [0, offset])
            if Lock.judge(level, offsets: LockOffsets(wheels: [0, offset])).isOpen { kernelOpen.append(offset) }
            if plain.reason(offsets: [0, offset]) == nil { plainOpen.append(offset) }
        }
        #expect(plainOpen == [3])
        #expect(kernelOpen == [3])
        let witness: [LockMove] = [LockMove(wheel: 1, direction: 1), LockMove(wheel: 1, direction: 1),
                                   LockMove(wheel: 1, direction: 1)]
        let certificate: PuzzleCertificate = try Self.certify(level, solution: witness)
        #expect(certificate.verdict == .valid)
        #expect(certificate.shortest == 3)
        #expect(min(3, 6 - 3) == 3)
    }

    // MARK: - Counterexample 2: handedness, impossibility certificate (SC-R03G0601-007)

    @Test func secondCounterexampleHasNoOpenSettingByEnumeration() throws {
        let level: GradientLocksmithLevel = try Fixture.second()
        let plain: PlainLock = Fixture.secondPlain
        // Plain: the first pin alone holds at offset 3, the second alone at offset 1.
        for offset in 0..<4 {
            #expect(plain.holds(pin: 0, offsets: [0, offset, 0]) == (offset == 3))
            #expect(plain.holds(pin: 1, offsets: [0, offset, 0]) == (offset == 1))
        }
        var openCount: Int = 0
        for offsets in Self.settingsOfTwoFreeWheels(sectors: 4) {
            Self.expectAgreement(level, plain, offsets: offsets)
            if plain.reason(offsets: offsets) == nil { openCount += 1 }
            if Lock.judge(level, offsets: LockOffsets(wheels: offsets)).isOpen { openCount += 1 }
        }
        #expect(openCount == 0)
    }

    @Test func secondCounterexampleProductSearchRefutesEverySetting() throws {
        let level: GradientLocksmithLevel = try Fixture.second()
        let plain: PlainLock = Fixture.secondPlain
        #expect(level.freeWheels == [1, 2])
        var sizes: [Int] = []
        for _ in level.freeWheels { sizes.append(level.sectors) }
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 1_000, keepLimit: 100,
            violated: { (prefix: [Int]) -> Int? in
                let partial: (offsets: LockOffsets, throughWheel: Int) = Lock.prefixOffsets(level, free: prefix)
                let violation: LockViolation? = Lock.firstViolation(level, offsets: partial.offsets,
                                                                    throughWheel: partial.throughWheel)
                return violation?.constraint
            },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == 0)
        #expect(found.isEmpty)
        // Constraint numbering: pin i → i; offsets 0, 1, 2 of wheel 1 fail pin 0, offset 3 fails pin 1.
        let expected: [RefutationEntry] = [.deadEnd(prefix: [0], constraint: 0), .deadEnd(prefix: [1], constraint: 0),
                                           .deadEnd(prefix: [2], constraint: 0), .deadEnd(prefix: [3], constraint: 1)]
        #expect(outcome.refutation?.entries == expected)
        // Plain: each dead end's pin is unmet for every offset of wheel 2.
        for entry in expected {
            guard case let .deadEnd(prefix, constraint) = entry else { continue }
            for second in 0..<4 {
                #expect(!plain.holds(pin: constraint, offsets: [0, prefix[0], second]))
            }
        }
        guard let refutation = outcome.refutation else {
            Issue.record("the search kept no refutation")
            return
        }
        let solutions: Int = try RefutationChecker.verify(
            refutation,
            violates: { (prefix: [Int], constraint: Int) -> Bool in
                let partial: (offsets: LockOffsets, throughWheel: Int) = Lock.prefixOffsets(level, free: prefix)
                let violation: LockViolation? = Lock.firstViolation(level, offsets: partial.offsets,
                                                                    throughWheel: partial.throughWheel)
                return violation?.constraint == constraint
            },
            solves: { (setting: [Int]) -> Bool in
                let full: (offsets: LockOffsets, throughWheel: Int) = Lock.prefixOffsets(level, free: setting)
                return Lock.judge(level, offsets: full.offsets).isOpen
            })
        #expect(solutions == 0)
    }

    @Test func secondCounterexampleCommitFailsImpossible() throws {
        let level: GradientLocksmithLevel = try Fixture.second()
        #expect(level.certifiedImpossible)
        #expect(Self.commitAtStart(level) == .failed(.impossible))
        let status: LockStatus = GradientLocksmithPlay.committedStatus(level: level, offsets: level.startOffsets,
                                                                      movesSpent: 0)
        #expect(status == .failed(.impossible))
    }

    // MARK: - Counterexample 3: the gear defeats the greedy order

    @Test func thirdCounterexampleGearedWheelRefusesATurn() throws {
        let level: GradientLocksmithLevel = try Fixture.third()
        #expect(level.freeWheels == [1, 2])
        var play: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
        let before: GradientLocksmithState = play.state
        let turn: GradientLocksmithAction = .turn(wheel: 3, direction: 1,
                                                  control: GradientLocksmithAction.controlID(wheel: 3), tick: 1)
        let result: Result<GradientLocksmithState, ActionRejected> = play.apply(turn)
        guard case let .failure(rejected) = result else {
            Issue.record("a turn of the geared wheel 3 was accepted")
            return
        }
        #expect(rejected.reason == .gearedWheel)
        #expect(play.state == before)
        #expect(Puzzle(level: level).apply(LockMove(wheel: 3, direction: 1), to: level.startOffsets) == nil)
    }

    @Test func thirdCounterexampleNoTurnOfWheelTwoAloneOpens() throws {
        let level: GradientLocksmithLevel = try Fixture.third()
        let plain: PlainLock = Fixture.thirdPlain
        // Plain: at the start only pin (2, 4) is unmet.
        #expect(plain.holds(pin: 0, offsets: [0, 0, 0, 0]))
        #expect(plain.holds(pin: 1, offsets: [0, 0, 0, 0]))
        #expect(!plain.holds(pin: 2, offsets: [0, 0, 0, 0]))
        #expect(Lock.judge(level, offsets: level.startOffsets).reason == .pinUnmet(seam: 2, spoke: 4))
        var offsets: LockOffsets = level.startOffsets
        for step in 0..<6 {
            #expect(offsets.wheels == [0, 0, step, 0])
            #expect(plain.reason(offsets: offsets.wheels) != nil)
            #expect(!Lock.judge(level, offsets: offsets).isOpen)
            offsets = Lock.turned(level, offsets: offsets, wheel: 2, by: 1)
        }
        #expect(offsets == level.startOffsets)
        // Were wheel 3 free, offset 3 would open; the gear never lets wheel 3 there alone.
        #expect(plain.reason(offsets: [0, 0, 0, 3]) == nil)
        #expect(Lock.judge(level, offsets: LockOffsets(wheels: [0, 0, 0, 3])).isOpen)
    }

    @Test func thirdCounterexampleOpensUniquelyAndCertifies() throws {
        let level: GradientLocksmithLevel = try Fixture.third()
        let plain: PlainLock = Fixture.thirdPlain
        var kernelOpen: [[Int]] = []
        var plainOpen: [[Int]] = []
        var reached: Set<LockOffsets> = []
        var rowStart: LockOffsets = level.startOffsets
        for first in 0..<6 {
            var offsets: LockOffsets = rowStart
            for second in 0..<6 {
                // Plain: wheel 3 follows wheel 1 against it, at (−r_1) mod 6.
                let expected: [Int] = [0, first, second, (6 - first) % 6]
                #expect(offsets.wheels == expected)
                reached.insert(offsets)
                Self.expectAgreement(level, plain, offsets: expected)
                if Lock.judge(level, offsets: offsets).isOpen { kernelOpen.append(offsets.wheels) }
                if plain.reason(offsets: expected) == nil { plainOpen.append(expected) }
                offsets = Lock.turned(level, offsets: offsets, wheel: 2, by: 1)
            }
            rowStart = Lock.turned(level, offsets: rowStart, wheel: 1, by: 1)
        }
        #expect(reached.count == 36)
        #expect(plainOpen == [[0, 3, 0, 3]])
        #expect(kernelOpen == [[0, 3, 0, 3]])
        let full: (offsets: LockOffsets, throughWheel: Int) = Lock.prefixOffsets(level, free: [3, 0])
        #expect(full.offsets == LockOffsets(wheels: [0, 3, 0, 3]))
        #expect(full.throughWheel == 3)
        let witness: [LockMove] = [LockMove(wheel: 1, direction: 1), LockMove(wheel: 1, direction: 1),
                                   LockMove(wheel: 1, direction: 1)]
        let certificate: PuzzleCertificate = try Self.certify(level, solution: witness)
        #expect(certificate.verdict == .valid)
        #expect(certificate.shortest == 3)
        #expect(certificate.solvedStates == 1)
        // Either way round: three turns of wheel 1 by −1 also open it.
        var play: GradientLocksmithPlay = GradientLocksmithPlay(level: level)
        for tick in 1...3 {
            _ = play.apply(.turn(wheel: 1, direction: -1, control: GradientLocksmithAction.controlID(wheel: 1),
                                 tick: tick))
        }
        #expect(play.state.offsets == LockOffsets(wheels: [0, 3, 0, 3]))
        #expect(play.judgement.isOpen)
        _ = play.apply(.commit(control: "commit", tick: 4))
        #expect(play.state.status == .solved)
    }
}
