// ScenarioScriptPairsTests — feature R03-G07-10 T-R03G0710-003 (agent B) (research R2 B2, B3; FR-R03G0710-012;
// contract specs/r03-g07-10-implementation-lock-and-device-read/contracts/api.md): the shared first-unsolved-pair
// fail, first-pair sweep and ordered-if-legal pick produce exactly the entries, steps, cores, digests and choices
// Gradient Locksmith's and Color Alchemy Spires' own `fail`, `sweep`, `compatibilityTurns` and `targetBuild`
// produce. Each lift is played next to a copy of the games' code (written below on a test-only counter game, seed 0)
// and the two must agree; the failure paths (no qualifying pair, not at the start, a solved start, no pair, no
// budget, each failing condition of the pick) break the script or fall back as the games' code does. Seed 0, no
// clock.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence

/// A one-counter puzzle: `counter.step [delta]` moves the value by a whole delta of −3 … 3 (0 and a move below 0 are
/// refused) while the budget allows; `play.commit` solves when the value is on the target, fails when the budget is
/// spent and is refused otherwise. A finished play refuses everything. Seed 0 prepares start 0, value 0, target 1,
/// budget 4.
private struct PairCounterCore: ExperienceCore, Codable, Equatable {
    var start = 0
    var value = 0
    var target = 1
    var spent = 0
    var budget = 4
    var finished: String?

    static var migrations: MigrationChain { MigrationChain(currentVersion: 1) }
    static var controls: [ExperienceControl] {
        [ExperienceControl(id: "counter.step", ranges: [-3...3]), ExperienceControl(id: "play.commit")]
    }
    static func prepare(seed: UInt64) async throws -> PairCounterCore { PairCounterCore() }
    mutating func update(step: Int) {}
    mutating func apply(_ action: ExperienceAction) -> ActionResult {
        guard finished == nil else { return .rejected(.rule(code: "over")) }
        if action.control == "play.commit" {
            if value == target {
                finished = PuzzleCoreParts.solvedCode
                return .accepted
            }
            guard spent >= budget else { return .rejected(.rule(code: "open")) }
            finished = PuzzleCoreParts.failedCode
            return .accepted
        }
        let delta = Int(action.values[0])
        guard delta != 0, spent < budget, PairCounterCore.moved(value, by: delta) != nil else {
            return .rejected(.rule(code: "refused"))
        }
        value += delta
        spent += 1
        return .accepted
    }
    mutating func reset() { self = PairCounterCore() }
    func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        builder.add(start)
        builder.add(value)
        builder.add(target)
        builder.add(spent)
        builder.add(budget)
        builder.add(finished ?? "")
    }
    var outcome: ExperienceOutcome? {
        guard let code = finished else { return nil }
        return ExperienceOutcome(code: code)
    }

    /// The counter's move rule (the analog of `GradientLocksmithPuzzle.apply` and `ColorAlchemySpiresField.apply`):
    /// the moved value, or nil below 0.
    static func moved(_ value: Int, by delta: Int) -> Int? {
        value + delta < 0 ? nil : value + delta
    }

    /// A move as its control and values (the analog of the games' `command(_:)`).
    static func command(_ delta: Int) -> (control: String, values: [Double]) {
        ("counter.step", [Double(delta)])
    }
}

/// The games' own code, copied with the game's names replaced by the counter's, for comparison with the lifts.
extension ScenarioScript where Core == PairCounterCore {
    /// Gradient Locksmith's `fail`: its turned setting always exists, so only a setting that opens skips a pair.
    fileprivate mutating func locksmithFail(_ pairs: [(move: Int, back: Int)]) {
        let target: Int = core.target
        let base: Int = core.value
        require(base == core.start)
        require(!(base == target))
        let closed: (move: Int, back: Int)? = pairs.first(where: { (pair: (move: Int, back: Int)) -> Bool in
            let turned: Int = base + pair.move
            return !(turned == target)
        })
        guard let pair = closed else {
            require(false)
            return
        }
        let remaining: Int = core.budget - core.spent
        spendAndFail(PairCounterCore.command(pair.move), PairCounterCore.command(pair.back), count: remaining,
                     failedCode: PuzzleCoreParts.failedCode)
    }

    /// Color Alchemy Spires' `fail`: a move that does not apply (`apply == nil`) skips its pair.
    fileprivate mutating func spiresFail(_ pairs: [(move: Int, back: Int)]) {
        let target: Int = core.target
        let base: Int = core.value
        require(base == core.start)
        require(!(base == target))
        let unsolved: (move: Int, back: Int)? = pairs.first(where: { (pair: (move: Int, back: Int)) -> Bool in
            guard let moved = PairCounterCore.moved(base, by: pair.move) else { return false }
            return !(moved == target)
        })
        guard let pair = unsolved else {
            require(false)
            return
        }
        let remaining: Int = core.budget - core.spent
        spendAndFail(PairCounterCore.command(pair.move), PairCounterCore.command(pair.back), count: remaining,
                     failedCode: PuzzleCoreParts.failedCode)
    }

    /// Gradient Locksmith's and Color Alchemy Spires' `sweep` (the same lines in both).
    fileprivate mutating func gamesSweep(_ pairs: [(move: Int, back: Int)], firstSteps: Int) {
        require(core.value == core.start)
        guard let pair = pairs.first else {
            require(false)
            return
        }
        let remaining: Int = core.budget - core.spent
        sendAlternating(PairCounterCore.command(pair.move), PairCounterCore.command(pair.back), count: remaining,
                        firstSteps: firstSteps)
    }

    /// The lifted fail as both games call it; `applies` false gives Gradient Locksmith's `solvesAfter` (never nil),
    /// true Color Alchemy Spires' (nil when the move does not apply).
    fileprivate mutating func liftedFail(_ pairs: [(move: Int, back: Int)], applies: Bool) {
        let target: Int = core.target
        let base: Int = core.value
        failOnFirstUnsolvedPair(pairs, atStart: base == core.start, startSolved: base == target,
                                solvesAfter: { (move: Int) -> Bool? in
                                    if !applies { return base + move == target }
                                    guard let moved = PairCounterCore.moved(base, by: move) else { return nil }
                                    return moved == target
                                },
                                command: PairCounterCore.command, remaining: core.budget - core.spent,
                                failedCode: PuzzleCoreParts.failedCode)
    }

    /// The lifted sweep as both games call it.
    fileprivate mutating func liftedSweep(_ pairs: [(move: Int, back: Int)], firstSteps: Int) {
        sweepFirstPair(pairs, atStart: core.value == core.start, command: PairCounterCore.command,
                       remaining: core.budget - core.spent, firstSteps: firstSteps)
    }

    /// Gradient Locksmith's `compatibilityTurns` loop on the counter (precheck: as many moves as the witness; reached:
    /// on the target and judged solved).
    fileprivate static func locksmithOrder(_ ordered: [Int], witness: [Int], start: Int, goal: Int,
                                           movesLeft: Int) -> [Int] {
        var offsets: Int = start
        var legal: Bool = ordered.count == witness.count && ordered.count <= movesLeft
        for move in ordered where legal {
            if let next = PairCounterCore.moved(offsets, by: move) {
                offsets = next
            } else {
                legal = false
            }
        }
        return legal && offsets == goal && offsets >= 0 ? ordered : witness
    }

    /// Color Alchemy Spires' `targetBuild` loop on the counter (precheck: not empty; reached: on the target).
    fileprivate static func spiresOrder(_ ordered: [Int], witness: [Int], start: Int, goal: Int,
                                        movesLeft: Int) -> [Int] {
        var stacks: Int = start
        var legal: Bool = !ordered.isEmpty && ordered.count <= movesLeft
        for move in ordered where legal {
            if let next = PairCounterCore.moved(stacks, by: move) {
                stacks = next
            } else {
                legal = false
            }
        }
        return legal && stacks == goal ? ordered : witness
    }
}

/// One case of the ordered-if-legal comparison.
private struct OrderCase {
    var ordered: [Int]
    var witness: [Int]
    var movesLeft: Int
}

@Suite struct ScenarioScriptPairsTests {
    private typealias Script = ScenarioScript<PairCounterCore>
    private typealias Pair = (move: Int, back: Int)

    /// A recording script on `core` (default: the seed-0 opening, start 0, value 0, target 1, budget 4).
    private static func script(_ core: PairCounterCore = PairCounterCore()) throws -> Script {
        var script = Script(id: try #require(ExperienceID(rawValue: "r03-g99.pairs-test")), core: core)
        script.recordsDigests = true
        return script
    }

    /// Whether two scripts played the same entries to the same step, core, digest and broken flag.
    private static func same(_ lhs: Script, _ rhs: Script) -> Bool {
        lhs.entries == rhs.entries && lhs.step == rhs.step && lhs.core == rhs.core && lhs.broken == rhs.broken
            && lhs.digest() == rhs.digest()
    }

    /// The deltas of the entries' actions, the commit as nil.
    private static func deltas(_ script: Script) -> [Int?] {
        var result: [Int?] = []
        for entry in script.entries {
            guard let action = entry.action else { continue }
            result.append(action.control == "counter.step" ? action.values.first.map { Int($0) } : nil)
        }
        return result
    }

    // MARK: failOnFirstUnsolvedPair

    @Test func theFailEqualsLocksmithsLoopForEvenAndOddBudgets() throws {
        // +1 solves (target 1), so the pair (+2, −2) is played.
        let pairs: [Pair] = [(move: 1, back: -1), (move: 2, back: -2)]
        for spent in [0, 1] {
            var lifted = try Self.script(PairCounterCore(spent: spent))
            lifted.liftedFail(pairs, applies: false)
            var games = try Self.script(PairCounterCore(spent: spent))
            games.locksmithFail(pairs)
            #expect(Self.same(lifted, games))
            #expect(!lifted.broken)
            #expect(lifted.entries.count == 4 - spent + 1)
            #expect(lifted.entries.map(\.steps) == Array(repeating: 1, count: 4 - spent + 1))
            #expect(Self.deltas(lifted).first == 2)
            #expect(lifted.entries.last?.action == ScriptedAction("play.commit", []))
            #expect(lifted.core.outcome?.code == PuzzleCoreParts.failedCode)
        }
    }

    @Test func theFailSkipsAPairWhoseMoveDoesNotApplyAsSpiresLoopDoes() throws {
        // −1 does not apply from 0 (nil), +1 solves, so the pair (+2, −2) is played.
        let pairs: [Pair] = [(move: -1, back: 1), (move: 1, back: -1), (move: 2, back: -2)]
        var lifted = try Self.script()
        lifted.liftedFail(pairs, applies: true)
        var games = try Self.script()
        games.spiresFail(pairs)
        #expect(Self.same(lifted, games))
        #expect(!lifted.broken)
        #expect(Self.deltas(lifted) == [2, -2, 2, -2, nil])
        #expect(lifted.core.outcome?.code == PuzzleCoreParts.failedCode)
    }

    @Test func aFailWithNoQualifyingPairBreaksAndSendsNothing() throws {
        let pairs: [Pair] = [(move: -1, back: 1), (move: 1, back: -1)]
        var lifted = try Self.script()
        lifted.liftedFail(pairs, applies: true)
        var games = try Self.script()
        games.spiresFail(pairs)
        #expect(Self.same(lifted, games))
        #expect(lifted.broken)
        #expect(lifted.entries.isEmpty)
        #expect(lifted.core == PairCounterCore())

        var none = try Self.script()
        none.liftedFail([], applies: false)
        var gamesNone = try Self.script()
        gamesNone.locksmithFail([])
        #expect(Self.same(none, gamesNone))
        #expect(none.broken)
        #expect(none.entries.isEmpty)
    }

    @Test func aFailAwayFromTheStartBreaksAndPlaysOnAsTheGamesDo() throws {
        let pairs: [Pair] = [(move: 1, back: -1), (move: 2, back: -2)]
        let away = PairCounterCore(start: 0, value: 2)
        var lifted = try Self.script(away)
        lifted.liftedFail(pairs, applies: false)
        var games = try Self.script(away)
        games.locksmithFail(pairs)
        #expect(Self.same(lifted, games))
        #expect(lifted.broken)
        #expect(Self.deltas(lifted).first == 1)
    }

    @Test func aFailFromASolvedStartBreaks() throws {
        let pairs: [Pair] = [(move: 1, back: -1)]
        let solved = PairCounterCore(target: 0)
        var lifted = try Self.script(solved)
        lifted.liftedFail(pairs, applies: true)
        var games = try Self.script(solved)
        games.spiresFail(pairs)
        #expect(Self.same(lifted, games))
        #expect(lifted.broken)
    }

    // MARK: sweepFirstPair

    @Test func theSweepEqualsTheGamesLoop() throws {
        // The first pair is taken even though its move solves: the sweep never commits.
        let pairs: [Pair] = [(move: 1, back: -1), (move: 2, back: -2)]
        for firstSteps in [1, 5] {
            var lifted = try Self.script()
            lifted.liftedSweep(pairs, firstSteps: firstSteps)
            var games = try Self.script()
            games.gamesSweep(pairs, firstSteps: firstSteps)
            #expect(Self.same(lifted, games))
            #expect(!lifted.broken)
            #expect(lifted.entries.map(\.steps) == [firstSteps, 1, 1, 1])
            #expect(Self.deltas(lifted) == [1, -1, 1, -1])
            #expect(lifted.core.value == 0)
            #expect(lifted.core.outcome == nil)
        }
    }

    @Test func aSweepWithNoPairOrNoBudgetBreaksAndSendsNothing() throws {
        var noPair = try Self.script()
        noPair.liftedSweep([], firstSteps: 1)
        var gamesNoPair = try Self.script()
        gamesNoPair.gamesSweep([], firstSteps: 1)
        #expect(Self.same(noPair, gamesNoPair))
        #expect(noPair.broken)
        #expect(noPair.entries.isEmpty)

        let spent = PairCounterCore(spent: 4)
        let pairs: [Pair] = [(move: 1, back: -1)]
        var noBudget = try Self.script(spent)
        noBudget.liftedSweep(pairs, firstSteps: 1)
        var gamesNoBudget = try Self.script(spent)
        gamesNoBudget.gamesSweep(pairs, firstSteps: 1)
        #expect(Self.same(noBudget, gamesNoBudget))
        #expect(noBudget.broken)
        #expect(noBudget.entries.isEmpty)
    }

    @Test func aSweepAwayFromTheStartBreaksAndPlaysOnAsTheGamesDo() throws {
        let away = PairCounterCore(start: 0, value: 2)
        let pairs: [Pair] = [(move: 1, back: -1)]
        var lifted = try Self.script(away)
        lifted.liftedSweep(pairs, firstSteps: 2)
        var games = try Self.script(away)
        games.gamesSweep(pairs, firstSteps: 2)
        #expect(Self.same(lifted, games))
        #expect(lifted.broken)
        #expect(lifted.entries.count == 4)
    }

    // MARK: orderedIfLegal

    /// The pick with the counter's move rule from 0 to the goal 3 and the given precheck.
    private static func pick(_ ordered: [Int], fallback: [Int], movesLeft: Int, precheck: Bool) -> [Int] {
        Script.orderedIfLegal(ordered, fallback: fallback, start: 0, movesLeft: movesLeft, precheck: precheck,
                              apply: { (move: Int, state: Int) -> Int? in PairCounterCore.moved(state, by: move) },
                              reached: { (state: Int) -> Bool in state == 3 })
    }

    @Test func theOrderedMovesAreReturnedWhenLegal() {
        // Exactly as many moves as are left still fits.
        #expect(Self.pick([1, 2], fallback: [2, 1], movesLeft: 2, precheck: true) == [1, 2])
        #expect(Self.pick([1, 2], fallback: [2, 1], movesLeft: 9, precheck: true) == [1, 2])
    }

    @Test func aFailedPrecheckFallsBack() {
        #expect(Self.pick([1, 2], fallback: [2, 1], movesLeft: 2, precheck: false) == [2, 1])
    }

    @Test func tooManyMovesFallBack() {
        #expect(Self.pick([1, 2], fallback: [3], movesLeft: 1, precheck: true) == [3])
    }

    @Test func aMoveThatDoesNotApplyFallsBackAndStopsTrying() {
        var calls = 0
        let result = Script.orderedIfLegal([-1, 3, 1], fallback: [3], start: 0, movesLeft: 3, precheck: true,
                                           apply: { (move: Int, state: Int) -> Int? in
                                               calls += 1
                                               return PairCounterCore.moved(state, by: move)
                                           },
                                           reached: { (state: Int) -> Bool in state == 3 })
        #expect(result == [3])
        #expect(calls == 1)
    }

    @Test func anEndThatIsNotReachedFallsBack() {
        #expect(Self.pick([1, 1], fallback: [3], movesLeft: 2, precheck: true) == [3])
    }

    @Test func thePickEqualsBothGamesLoops() {
        let cases: [OrderCase] = [
            OrderCase(ordered: [1, 2], witness: [2, 1], movesLeft: 2),
            OrderCase(ordered: [1, 2], witness: [2, 1], movesLeft: 1),
            OrderCase(ordered: [1, 2], witness: [3], movesLeft: 5),
            OrderCase(ordered: [-1, 2, 2], witness: [2, 1], movesLeft: 5),
            OrderCase(ordered: [1, 1], witness: [2, 1], movesLeft: 5),
            OrderCase(ordered: [], witness: [], movesLeft: 5),
            OrderCase(ordered: [3], witness: [], movesLeft: 0),
        ]
        for item in cases {
            let locksmith = Self.pick(item.ordered, fallback: item.witness, movesLeft: item.movesLeft,
                                      precheck: item.ordered.count == item.witness.count)
            #expect(locksmith == Script.locksmithOrder(item.ordered, witness: item.witness, start: 0, goal: 3,
                                                       movesLeft: item.movesLeft))
            let spires = Self.pick(item.ordered, fallback: item.witness, movesLeft: item.movesLeft,
                                   precheck: !item.ordered.isEmpty)
            #expect(spires == Script.spiresOrder(item.ordered, witness: item.witness, start: 0, goal: 3,
                                                 movesLeft: item.movesLeft))
        }
    }

    @Test func theLiftsAreDeterministic() throws {
        let pairs: [Pair] = [(move: -1, back: 1), (move: 2, back: -2)]
        var specs: [ScenarioSpec] = []
        for _ in 0..<2 {
            var script = try Self.script()
            let initial = try #require(script.digest())
            script.liftedFail(pairs, applies: true)
            specs.append(try #require(script.spec("fail", seed: 0, initial: initial)))
        }
        #expect(specs[0] == specs[1])
    }
}
#endif
