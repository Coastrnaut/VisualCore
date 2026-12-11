// ScenarioScriptOrderTests — feature R03-G08-10 T-R03G0810-007 (agent C) (research R2 C4, C5; FR-R03G0810-012;
// contract specs/r03-g08-10-implementation-lock-and-device-read/contracts/api.md, section "VisualCoreExperience"):
// the shared stable sort by an integer key list equals Gradient Locksmith's `wheelOrderTurns` and Bessel Fountain's
// `slotDialOrderSteps` (copied below on literal moves with ties), keeps ties in input order, sorts a shorter prefix
// key first, never drops or duplicates a move and puts Phase Prism's harmonics before its phases; the shared
// first-unsolved-pair pick equals B2's own pick, skips a pair whose move does not apply (nil) or solves (true),
// returns the first that leaves the level unsolved and gives nil when none does. Literal inputs, no clock.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence

/// A core with no rules, only to name a `ScenarioScript` for the static picks (they hold no script state).
private struct OrderTestCore: ExperienceCore, Codable, Equatable {
    static var migrations: MigrationChain { MigrationChain(currentVersion: 1) }
    static var controls: [ExperienceControl] { [] }
    static func prepare(seed: UInt64) async throws -> OrderTestCore { OrderTestCore() }
    mutating func update(step: Int) {}
    mutating func apply(_ action: ExperienceAction) -> ActionResult { .rejected(.rule(code: "none")) }
    mutating func reset() {}
    func writeDigest(into builder: inout DigestBuilder) throws(DigestError) { builder.add(0) }
}

/// A Gradient Locksmith turn: a wheel and a direction; `tag` names the move in the input.
private struct TestTurn: Equatable {
    var wheel: Int
    var direction: Int
    var tag: Int
}

/// Bessel Fountain's two dials of a slot.
private enum TestDial: Equatable {
    case mode
    case level
}

/// A Bessel Fountain step: a slot, a dial and a delta; `tag` names the move in the input.
private struct TestStep: Equatable {
    var slot: Int
    var dial: TestDial
    var delta: Int
    var tag: Int
}

/// Phase Prism's two move kinds.
private enum TestPrismKind: Equatable {
    case phase
    case harmonic
}

/// A Phase Prism move: a kind, a dial index and a direction; `tag` names the move in the input.
private struct TestPrismMove: Equatable {
    var kind: TestPrismKind
    var index: Int
    var direction: Int
    var tag: Int
}

/// A tagged move with an explicit key, for the generic sort rules.
private struct KeyedMove: Equatable {
    var key: [Int]
    var tag: Int
}

/// The games' own sorts, copied with the games' types replaced by the test types, for comparison with C4.
private enum GameSorts {
    /// Gradient Locksmith's `wheelOrderTurns` (GradientLocksmithScenarios.swift 312–322) on `turns`.
    static func wheelOrderTurns(_ turns: [TestTurn]) -> [TestTurn] {
        let indexed: [(index: Int, move: TestTurn)] = turns.enumerated().map {
            (pair: (offset: Int, element: TestTurn)) -> (index: Int, move: TestTurn) in
            (index: pair.offset, move: pair.element)
        }
        let sorted: [(index: Int, move: TestTurn)] = indexed.sorted {
            (lhs: (index: Int, move: TestTurn), rhs: (index: Int, move: TestTurn)) -> Bool in
            lhs.move.wheel != rhs.move.wheel ? lhs.move.wheel < rhs.move.wheel : lhs.index < rhs.index
        }
        return sorted.map { (item: (index: Int, move: TestTurn)) -> TestTurn in item.move }
    }

    /// Bessel Fountain's `slotDialOrderSteps` (BesselFountainScenarios.swift 379–393) on `steps`.
    static func slotDialOrderSteps(_ steps: [TestStep]) -> [TestStep] {
        let indexed: [(index: Int, move: TestStep)] = steps.enumerated().map {
            (pair: (offset: Int, element: TestStep)) -> (index: Int, move: TestStep) in
            (index: pair.offset, move: pair.element)
        }
        let sorted: [(index: Int, move: TestStep)] = indexed.sorted {
            (lhs: (index: Int, move: TestStep), rhs: (index: Int, move: TestStep)) -> Bool in
            let lhsDial: Int = lhs.move.dial == .mode ? 0 : 1
            let rhsDial: Int = rhs.move.dial == .mode ? 0 : 1
            if lhs.move.slot != rhs.move.slot { return lhs.move.slot < rhs.move.slot }
            if lhsDial != rhsDial { return lhsDial < rhsDial }
            return lhs.index < rhs.index
        }
        return sorted.map { (item: (index: Int, move: TestStep)) -> TestStep in item.move }
    }

    /// B2's own pick (`failOnFirstUnsolvedPair` before the lift) on `pairs`.
    static func b2Pick(_ pairs: [(move: Int, back: Int)], solvesAfter: (Int) -> Bool?) -> (move: Int, back: Int)? {
        pairs.first(where: { (pair: (move: Int, back: Int)) -> Bool in
            solvesAfter(pair.move) == false
        })
    }
}

@Suite struct ScenarioScriptOrderTests {
    private typealias Script = ScenarioScript<OrderTestCore>
    private typealias Pair = (move: Int, back: Int)

    /// Gradient Locksmith's key.
    private static func wheelKey(_ turn: TestTurn) -> [Int] { [turn.wheel] }

    /// Bessel Fountain's key: slot, then the mode dial (0) before the level dial (1).
    private static func slotDialKey(_ step: TestStep) -> [Int] { [step.slot, step.dial == .mode ? 0 : 1] }

    /// Phase Prism's key: harmonic (0) before phase (1), then the dial index.
    private static func prismKey(_ move: TestPrismMove) -> [Int] { [move.kind == .harmonic ? 0 : 1, move.index] }

    /// The tags of `moves` in input order sorted ascending (a permutation check that ignores order).
    private static func sortedTags(_ tags: [Int]) -> [Int] { tags.sorted() }

    /// The judge of a table: nil for a move not in it (the move does not apply), else the table's verdict.
    private static func judge(_ table: [Int: Bool]) -> (Int) -> Bool? {
        { (move: Int) -> Bool? in table[move] }
    }

    // MARK: stablySorted

    @Test func equalKeysKeepTheirInputOrder() {
        let moves: [KeyedMove] = [
            KeyedMove(key: [2], tag: 0), KeyedMove(key: [1], tag: 1), KeyedMove(key: [2], tag: 2),
            KeyedMove(key: [1], tag: 3), KeyedMove(key: [2], tag: 4), KeyedMove(key: [0], tag: 5),
        ]
        let sorted = Script.stablySorted(moves, by: { (move: KeyedMove) -> [Int] in move.key })
        #expect(sorted.map { (move: KeyedMove) -> Int in move.tag } == [5, 1, 3, 0, 2, 4])
    }

    @Test func aShorterPrefixKeySortsFirst() {
        let moves: [KeyedMove] = [
            KeyedMove(key: [1, 0], tag: 0), KeyedMove(key: [1], tag: 1), KeyedMove(key: [0, 5], tag: 2),
            KeyedMove(key: [], tag: 3), KeyedMove(key: [1, 0, 0], tag: 4), KeyedMove(key: [1], tag: 5),
        ]
        let sorted = Script.stablySorted(moves, by: { (move: KeyedMove) -> [Int] in move.key })
        #expect(sorted.map { (move: KeyedMove) -> Int in move.tag } == [3, 2, 1, 5, 0, 4])
    }

    @Test func theOutputIsAPermutation() {
        let moves: [KeyedMove] = [
            KeyedMove(key: [3, 1], tag: 0), KeyedMove(key: [3, 1], tag: 1), KeyedMove(key: [0], tag: 2),
            KeyedMove(key: [3, 0], tag: 3), KeyedMove(key: [0], tag: 4), KeyedMove(key: [3, 1], tag: 5),
            KeyedMove(key: [-2], tag: 6),
        ]
        let sorted = Script.stablySorted(moves, by: { (move: KeyedMove) -> [Int] in move.key })
        #expect(sorted.count == moves.count)
        let inputTags: [Int] = moves.map { (move: KeyedMove) -> Int in move.tag }
        let outputTags: [Int] = sorted.map { (move: KeyedMove) -> Int in move.tag }
        #expect(Self.sortedTags(outputTags) == Self.sortedTags(inputTags))
        #expect(Set(outputTags).count == outputTags.count)
    }

    @Test func emptyAndSingleListsAreUnchanged() {
        let none: [KeyedMove] = []
        #expect(Script.stablySorted(none, by: { (move: KeyedMove) -> [Int] in move.key }).isEmpty)
        let one: [KeyedMove] = [KeyedMove(key: [7], tag: 0)]
        #expect(Script.stablySorted(one, by: { (move: KeyedMove) -> [Int] in move.key }) == one)
    }

    @Test func theKeyIsReadOncePerMove() {
        let moves: [KeyedMove] = [
            KeyedMove(key: [2], tag: 0), KeyedMove(key: [1], tag: 1), KeyedMove(key: [2], tag: 2),
            KeyedMove(key: [0], tag: 3),
        ]
        var calls = 0
        _ = Script.stablySorted(moves, by: { (move: KeyedMove) -> [Int] in
            calls += 1
            return move.key
        })
        #expect(calls == moves.count)
    }

    @Test func theWheelKeyEqualsLocksmithsWheelOrderTurns() {
        let lists: [[TestTurn]] = [
            [
                TestTurn(wheel: 2, direction: 1, tag: 0), TestTurn(wheel: 0, direction: -1, tag: 1),
                TestTurn(wheel: 2, direction: -1, tag: 2), TestTurn(wheel: 1, direction: 1, tag: 3),
                TestTurn(wheel: 0, direction: 1, tag: 4), TestTurn(wheel: 2, direction: 1, tag: 5),
            ],
            [
                TestTurn(wheel: 3, direction: 1, tag: 0), TestTurn(wheel: 3, direction: 1, tag: 1),
                TestTurn(wheel: 3, direction: -1, tag: 2),
            ],
            [TestTurn(wheel: 1, direction: 1, tag: 0)],
            [],
        ]
        for turns in lists {
            #expect(Script.stablySorted(turns, by: Self.wheelKey) == GameSorts.wheelOrderTurns(turns))
        }
    }

    @Test func theSlotDialKeyEqualsFountainsSlotDialOrderSteps() {
        let lists: [[TestStep]] = [
            [
                TestStep(slot: 1, dial: .level, delta: 1, tag: 0), TestStep(slot: 0, dial: .level, delta: -1, tag: 1),
                TestStep(slot: 1, dial: .mode, delta: 1, tag: 2), TestStep(slot: 0, dial: .mode, delta: 1, tag: 3),
                TestStep(slot: 1, dial: .level, delta: -1, tag: 4), TestStep(slot: 0, dial: .mode, delta: -1, tag: 5),
                TestStep(slot: 2, dial: .mode, delta: 1, tag: 6), TestStep(slot: 1, dial: .mode, delta: -1, tag: 7),
            ],
            [
                TestStep(slot: 0, dial: .level, delta: 1, tag: 0), TestStep(slot: 0, dial: .level, delta: 1, tag: 1),
                TestStep(slot: 0, dial: .mode, delta: 1, tag: 2),
            ],
            [],
        ]
        for steps in lists {
            #expect(Script.stablySorted(steps, by: Self.slotDialKey) == GameSorts.slotDialOrderSteps(steps))
        }
    }

    @Test func thePrismKeyPutsHarmonicsFirstByIndex() {
        let moves: [TestPrismMove] = [
            TestPrismMove(kind: .phase, index: 1, direction: 1, tag: 0),
            TestPrismMove(kind: .harmonic, index: 2, direction: -1, tag: 1),
            TestPrismMove(kind: .phase, index: 0, direction: 1, tag: 2),
            TestPrismMove(kind: .harmonic, index: 0, direction: 1, tag: 3),
            TestPrismMove(kind: .harmonic, index: 2, direction: 1, tag: 4),
            TestPrismMove(kind: .phase, index: 1, direction: -1, tag: 5),
        ]
        let sorted = Script.stablySorted(moves, by: Self.prismKey)
        #expect(sorted.map { (move: TestPrismMove) -> Int in move.tag } == [3, 1, 4, 2, 0, 5])
        let kinds: [TestPrismKind] = sorted.map { (move: TestPrismMove) -> TestPrismKind in move.kind }
        #expect(kinds == [.harmonic, .harmonic, .harmonic, .phase, .phase, .phase])
    }

    @Test func theSortIsDeterministic() {
        let moves: [KeyedMove] = [
            KeyedMove(key: [1, 1], tag: 0), KeyedMove(key: [0], tag: 1), KeyedMove(key: [1, 1], tag: 2),
            KeyedMove(key: [1], tag: 3),
        ]
        let first = Script.stablySorted(moves, by: { (move: KeyedMove) -> [Int] in move.key })
        let second = Script.stablySorted(moves, by: { (move: KeyedMove) -> [Int] in move.key })
        #expect(first == second)
    }

    // MARK: firstUnsolvedPair

    @Test func aMoveThatDoesNotApplyOrSolvesIsSkipped() throws {
        let pairs: [Pair] = [(move: 1, back: -1), (move: 2, back: -2), (move: 3, back: -3), (move: 4, back: -4)]
        let pick = try #require(Script.firstUnsolvedPair(pairs, solvesAfter: Self.judge([2: true, 3: false, 4: false])))
        #expect(pick.move == 3)
        #expect(pick.back == -3)
    }

    @Test func aNilIsNeverTakenAsUnsolved() {
        let pairs: [Pair] = [(move: 1, back: -1), (move: 2, back: -2)]
        #expect(Script.firstUnsolvedPair(pairs, solvesAfter: Self.judge([:])) == nil)
    }

    @Test func noQualifyingPairGivesNil() {
        let pairs: [Pair] = [(move: 1, back: -1), (move: 2, back: -2), (move: 3, back: -3)]
        #expect(Script.firstUnsolvedPair(pairs, solvesAfter: Self.judge([1: true, 3: true])) == nil)
    }

    @Test func anEmptyListGivesNil() {
        let pairs: [Pair] = []
        var calls = 0
        let pick = Script.firstUnsolvedPair(pairs, solvesAfter: { (move: Int) -> Bool? in
            calls += 1
            return false
        })
        #expect(pick == nil)
        #expect(calls == 0)
    }

    @Test func pairsAfterThePickAreNotJudged() throws {
        let pairs: [Pair] = [(move: 1, back: -1), (move: 2, back: -2), (move: 3, back: -3)]
        var judged: [Int] = []
        let pick = try #require(Script.firstUnsolvedPair(pairs, solvesAfter: { (move: Int) -> Bool? in
            judged.append(move)
            return move == 1 ? nil : false
        }))
        #expect(pick.move == 2)
        #expect(pick.back == -2)
        #expect(judged == [1, 2])
    }

    @Test func thePickEqualsB2sOwnPick() {
        let pairs: [Pair] = [(move: -1, back: 1), (move: 2, back: -2), (move: 1, back: -1), (move: -2, back: 2)]
        let tables: [[Int: Bool]] = [
            [:],
            [-1: false],
            [-1: true, 2: false],
            [2: true, 1: false, -2: false],
            [-1: true, 2: true, 1: true, -2: true],
            [-2: false],
        ]
        for table in tables {
            let lifted = Script.firstUnsolvedPair(pairs, solvesAfter: Self.judge(table))
            let own = GameSorts.b2Pick(pairs, solvesAfter: Self.judge(table))
            #expect(lifted?.move == own?.move)
            #expect(lifted?.back == own?.back)
            #expect((lifted == nil) == (own == nil))
        }
    }
}
#endif
