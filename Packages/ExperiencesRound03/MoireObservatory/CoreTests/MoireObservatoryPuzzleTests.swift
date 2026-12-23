// MoireObservatoryPuzzleTests — feature R03-G22-01 T-R03G2201-010 (agent D) (User Story 5; SC-R03G2201-006; research
// S5; contracts/moire-observatory-core.md). Moire Observatory as a puzzle contract: the rules id and start; the moves
// in their fixed order (`MoireObservatorySky.moves`: every free layer in order, rotations 0 … 7 then offsets
// 0 … p − 1, the current value skipped; 19 on every one of the 768 reachable settings of `r03-g22-fx-small`, 11 on
// `r03-g22-locked`, whose locked layers 0 and 1 keep their stored dials); `apply` returns nil exactly where the play
// refuses the edit (an unknown layer, a value outside its dial, a locked layer, an unchanged value) and otherwise gives
// the play's setting (the budget belongs to the play, not to the rules); `isSolved` equals "`physicalJudge` is
// solved" and the independent judgement on every reachable setting of the nine levels with a judgement digest (1 of
// the fixture's 768); the test's own breadth-first search finds the only solving setting `2/1,0/1,2/1` 4 edits away
// by exactly 24 shortest sequences (4! orders of the witness's four edits on four distinct dials), the farthest
// setting 4 edits away and 1 / 19 / 125 / 329 / 294 settings at 0 … 4 edits (1 / 20 / 145 / 474 / 768 within);
// `PuzzleValidator.certify` of a `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 4)` and the
// witness (l1 rotation 0, l1 offset 1, l2 rotation 2, l2 offset 1) gives `valid` with shortest 4, one solved state,
// branching 19 and a saturated path count of 2 (SC-R03G2201-006); with maxLength 6 (the budget) it is `valid` too
// (the one solving setting is the only one reachable at all); `.solution` is `notUnique` (24 sequences); an illegal
// move is named and a witness that does not solve is refused.
//
// NOTE for the lead (explored count, research S5): `explored` is the number of settings the validator discovers
// within `maxLength` edits. The model gives 768 within 4 edits (every setting) and so 768 within 6; the values are
// printed and read from the first host run through `checkPin("explored…", …, "RECORD")`, compared with 768 there
// (soft: printed with the model value, bounded by 768); a difference is traced, not pinned blindly.
//
// Every number was produced by the lead's independent Python model (pins.py, model.py, levels2.py) on 2026-12-23.
// Explicit types, plain loops; every case runs in well under a second.
//
// ASSUMPTIONS (agent A's fixtures, binding names of the brief): `MoireObservatoryFixtures.fxSmall()`, `.cxParity()`,
// `.cxForbidden()`, `.cxStrays()`, `.pair()`, `.trio()`, `.quad()`, `.locked()`, `.tight()` throw
// `MoireObservatoryError`; `IndependentSky.judgement(_:_:)` gives the physical canonical text,
// `IndependentSky.reachable(_:)` the edit distances, `IndependentSky.shortestCount(_:to:)` the shortest sequences,
// `IndependentSky.setting(_:)` parses a setting line; `checkPin(_:_:_:)` takes (label, actual, pinned).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import MoireObservatoryCore

@Suite struct MoireObservatoryPuzzleTests {
    typealias Puzzle = MoireObservatoryPuzzle
    typealias Level = MoireObservatoryLevel
    typealias Sky = MoireObservatorySky
    typealias Play = MoireObservatoryPlay
    typealias Fixture = MoireObservatoryFixtures

    /// The validator's explored count on fx-small at maxLength 4: "RECORD" until the first host run is compared with
    /// the model's 768 (file header); then the lead pins it.
    static let pinnedExploredFour: String = "768"

    /// The validator's explored count on fx-small at maxLength 6: "RECORD" until the first host run is compared with
    /// the model's 768 (file header); then the lead pins it.
    static let pinnedExploredSix: String = "768"

    /// The model's number of settings within 4 (and 6) edits of the fixture's start.
    static let modelExplored: Int = 768

    /// The edit turning `layer` to rotation `value`.
    static func rot(_ layer: Int, _ value: Int) -> MoireDialEdit {
        MoireDialEdit(layer: layer, dial: .rotation, value: value)
    }

    /// The edit sliding `layer` to offset `value`.
    static func off(_ layer: Int, _ value: Int) -> MoireDialEdit {
        MoireDialEdit(layer: layer, dial: .offset, value: value)
    }

    /// The only solving setting of fx-small.
    static let smallSolution: String = "2/1,0/1,2/1"

    /// The fx-small witness written out: l1 rotation 0, l1 offset 1, l2 rotation 2, l2 offset 1.
    static let witness: [MoireDialEdit] = [rot(1, 0), off(1, 1), rot(2, 2), off(2, 1)]

    /// The play action of `edit` on `tick`, with the canonical layer id `l<k>` (also out of range: `l-1`, `l<n>`).
    static func action(_ edit: MoireDialEdit, tick: Int) -> MoireObservatoryAction {
        switch edit.dial {
        case .rotation:
            return .setRotation(layer: "l\(edit.layer)", value: edit.value, tick: tick)
        case .offset:
            return .setOffset(layer: "l\(edit.layer)", value: edit.value, tick: tick)
        }
    }

    /// Whether `judgement` is `solved`.
    static func isSolvedJudgement(_ judgement: MoireJudgement) -> Bool {
        if case .solved = judgement { return true }
        return false
    }

    /// Every setting reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [MoireSetting] {
        var seen: Set<MoireSetting> = [puzzle.start]
        var queue: [MoireSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: MoireSetting = queue[head]
            head += 1
            for candidate in puzzle.moves(in: state) {
                guard let next = puzzle.apply(candidate, to: state) else { continue }
                if !seen.contains(next) {
                    seen.insert(next)
                    queue.append(next)
                }
            }
        }
        return queue
    }

    /// The breadth-first distance of every reachable setting and the number of shortest edit sequences to it,
    /// counted independently of the validator (no saturation, solved settings expanded too).
    static func distancesAndCounts(_ puzzle: Puzzle) -> ([MoireSetting: Int], [MoireSetting: Int]) {
        var distance: [MoireSetting: Int] = [puzzle.start: 0]
        var count: [MoireSetting: Int] = [puzzle.start: 1]
        var queue: [MoireSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: MoireSetting = queue[head]
            head += 1
            let here: Int = distance[state] ?? 0
            let ways: Int = count[state] ?? 0
            for move in puzzle.moves(in: state) {
                guard let next = puzzle.apply(move, to: state) else { continue }
                if let known = distance[next] {
                    if known == here + 1 { count[next] = (count[next] ?? 0) + ways }
                } else {
                    distance[next] = here + 1
                    count[next] = ways
                    queue.append(next)
                }
            }
        }
        return (distance, count)
    }

    /// The moves of `state` written out by the contract: every free layer in order, rotations 0 … 7 then offsets
    /// 0 … p − 1, the current value skipped.
    static func expectedMoves(_ level: Level, _ state: MoireSetting) -> [MoireDialEdit] {
        var result: [MoireDialEdit] = []
        for layer in level.freeLayers {
            for value in 0..<8 where value != state.rotations[layer] { result.append(Self.rot(layer, value)) }
            for value in 0..<level.periods[layer] where value != state.offsets[layer] {
                result.append(Self.off(layer, value))
            }
        }
        return result
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        #expect(puzzle.rulesID == "r03-g22-moire-observatory")
        #expect(puzzle.start.line == "2/1,7/0,5/3")
        #expect(puzzle.start == puzzle.level.startSetting)
        #expect(puzzle.start.rotations == [2, 7, 5])
        #expect(puzzle.start.offsets == [1, 0, 3])
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try Fixture.locked())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start.line == "4/2,5/0,7/1")
        #expect(other.level.locked == [0, 1])
        #expect(other.level.freeLayers == [2])
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.fxSmall())
        // The start `2/1,7/0,5/3`: l1 rotations 0 … 6, offsets 1, 2; l2 rotations 0 … 4, 6, 7, offsets 0, 1, 2.
        let startMoves: [MoireDialEdit] = [
            Self.rot(1, 0), Self.rot(1, 1), Self.rot(1, 2), Self.rot(1, 3), Self.rot(1, 4), Self.rot(1, 5),
            Self.rot(1, 6), Self.off(1, 1), Self.off(1, 2),
            Self.rot(2, 0), Self.rot(2, 1), Self.rot(2, 2), Self.rot(2, 3), Self.rot(2, 4), Self.rot(2, 6),
            Self.rot(2, 7), Self.off(2, 0), Self.off(2, 1), Self.off(2, 2),
        ]
        #expect(startMoves.count == 19)
        #expect(small.moves(in: small.start) == startMoves)
        #expect(Sky.moves(small.level, small.start) == startMoves)
        let states: [MoireSetting] = Self.reachable(small)
        #expect(states.count == 768)
        var mismatches: Int = 0
        var widest: Int = 0
        var narrowest: Int = Int.max
        for state in states {
            let moves: [MoireDialEdit] = small.moves(in: state)
            if moves != Self.expectedMoves(small.level, state) {
                mismatches += 1
                Issue.record("moves differ at \(state.line)")
            }
            if moves != Sky.moves(small.level, state) {
                mismatches += 1
                Issue.record("puzzle and sky moves differ at \(state.line)")
            }
            widest = max(widest, moves.count)
            narrowest = min(narrowest, moves.count)
            if state.rotations[0] != 2 || state.offsets[0] != 1 { Issue.record("locked l0 moved at \(state.line)") }
        }
        #expect(mismatches == 0)
        #expect(widest == 19)
        #expect(narrowest == 19)
        // `r03-g22-locked`: only l2 (period 5, start 7/1): rotations 0 … 6, offsets 0, 2, 3, 4; l0 and l1 never.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedMoves: [MoireDialEdit] = [
            Self.rot(2, 0), Self.rot(2, 1), Self.rot(2, 2), Self.rot(2, 3), Self.rot(2, 4), Self.rot(2, 5),
            Self.rot(2, 6), Self.off(2, 0), Self.off(2, 2), Self.off(2, 3), Self.off(2, 4),
        ]
        #expect(locked.moves(in: locked.start) == lockedMoves)
        let lockedStates: [MoireSetting] = Self.reachable(locked)
        #expect(lockedStates.count == 40)
        for state in lockedStates {
            #expect(locked.moves(in: state) == Self.expectedMoves(locked.level, state), "state \(state.line)")
            #expect(locked.moves(in: state).count == 11, "state \(state.line)")
            #expect(state.rotations[0] == 4 && state.offsets[0] == 2, "state \(state.line)")
            #expect(state.rotations[1] == 5 && state.offsets[1] == 0, "state \(state.line)")
        }
    }

    @Test func applyRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let start: MoireSetting = small.start
        // Explicit refusals at the start: layers outside 0 … 2, the locked l0, values outside the dial, unchanged
        // values.
        let refused: [MoireDialEdit] = [
            Self.rot(3, 0), Self.rot(-1, 0), Self.off(100, 1), Self.rot(1, 8), Self.rot(1, -1), Self.off(1, 3),
            Self.off(2, 4), Self.off(2, -1), Self.rot(0, 0), Self.off(0, 0), Self.rot(1, 7), Self.off(2, 3),
            Self.rot(Int.max, 1), Self.off(Int.min, 0), Self.rot(2, Int.max), Self.off(1, Int.min),
        ]
        for move in refused {
            #expect(small.apply(move, to: start) == nil, "\(move)")
            #expect(Sky.applied(small.level, start, move) == nil, "\(move)")
        }
        #expect(small.apply(Self.rot(1, 0), to: start)?.line == "2/1,0/0,5/3")
        #expect(small.apply(Self.off(2, 1), to: start)?.line == "2/1,7/0,5/1")
        // A rotation edit keeps the offset; setting a dial back restores the setting.
        let turned: MoireSetting? = small.apply(Self.rot(2, 2), to: start)
        #expect(turned?.line == "2/1,7/0,2/3")
        if let turned {
            #expect(small.apply(Self.rot(2, 5), to: turned) == start)
            #expect(small.apply(Self.rot(2, 2), to: turned) == nil)
        }

        // After several prefixes, every layer −1 … n, every rotation −1 … 8 and every offset −1 … 6 is accepted by the
        // play exactly when `apply` gives a setting, and then with that setting and one more edit.
        let prefixes: [[MoireDialEdit]] = [[], [Self.witness[0], Self.witness[1]], Self.witness]
        var accepted: Int = 0
        var refusedCount: Int = 0
        for prefix in prefixes {
            let counts: (Int, Int) = Self.compareWithPlay(small, prefix: prefix)
            accepted += counts.0
            refusedCount += counts.1
        }
        // Per prefix: 5 layers × (10 rotations + 8 offsets) = 90 probes, 19 accepted.
        #expect(accepted == 57)
        #expect(refusedCount == 213)

        // `r03-g22-locked` (l0 and l1 locked): 90 probes, 11 accepted; counterexample 1: 4 × 18 probes, 8 accepted.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedCounts: (Int, Int) = Self.compareWithPlay(locked, prefix: [])
        #expect(lockedCounts.0 == 11)
        #expect(lockedCounts.1 == 79)
        #expect(locked.apply(Self.rot(0, 0), to: locked.start) == nil)
        #expect(locked.apply(Self.off(1, 1), to: locked.start) == nil)
        let parity: Puzzle = Puzzle(level: try Fixture.cxParity())
        let parityCounts: (Int, Int) = Self.compareWithPlay(parity, prefix: [])
        #expect(parityCounts.0 == 8)
        #expect(parityCounts.1 == 64)

        // The budget belongs to the play: with all 6 edits spent the play refuses an edit the rules still allow.
        var spent: Play = Play(level: small.level)
        let toggles: [Int] = [1, 0, 1, 0, 1, 0]
        for tick in 0..<toggles.count { _ = spent.apply(Self.action(Self.off(1, toggles[tick]), tick: tick)) }
        #expect(spent.edits == 6)
        #expect(spent.setting == start)
        let over: Result<Play.Outcome, ActionRejected> = spent.apply(Self.action(Self.rot(2, 2), tick: 6))
        #expect(over == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(small.apply(Self.rot(2, 2), to: spent.setting) != nil)
    }

    /// Plays `prefix` on `puzzle`'s level, then compares every layer −1 … n, every rotation −1 … 8 and every offset
    /// −1 … 6 with the play (budget left): the play accepts exactly when `apply` gives a setting, and then reaches it
    /// with one more edit; a refusal is an unknown layer, a value out of range, a locked layer or an unchanged value.
    /// Returns (accepted, refused).
    static func compareWithPlay(_ puzzle: Puzzle, prefix: [MoireDialEdit]) -> (Int, Int) {
        let level: Level = puzzle.level
        var base: Play = Play(level: level)
        var tick: Int = 0
        for move in prefix {
            let result: Result<Play.Outcome, ActionRejected> = base.apply(Self.action(move, tick: tick))
            #expect(result == .success(.open), "\(move)")
            tick += 1
        }
        #expect(base.edits == prefix.count)
        #expect(base.edits < level.budget)
        let state: MoireSetting = base.setting
        #expect(Sky.layerID(level, layer: level.layerCount) == nil)
        #expect(Sky.layerID(level, layer: -1) == nil)
        let refusals: Set<ActionRejected.Reason> = [.unknownLayer, .valueOutOfRange, .lockedLayer, .unchanged]
        let legal: [MoireDialEdit] = puzzle.moves(in: state)
        var probes: [MoireDialEdit] = []
        for layer in -1...level.layerCount {
            for value in -1...8 { probes.append(Self.rot(layer, value)) }
            for value in -1...6 { probes.append(Self.off(layer, value)) }
        }
        var accepted: Int = 0
        var refused: Int = 0
        for move in probes {
            let applied: MoireSetting? = puzzle.apply(move, to: state)
            #expect((applied != nil) == legal.contains(move), "\(move)")
            #expect(Sky.applied(level, state, move) == applied, "\(move)")
            var play: Play = base
            let result: Result<Play.Outcome, ActionRejected> = play.apply(Self.action(move, tick: tick))
            switch result {
            case .success:
                #expect(play.setting == applied, "\(move)")
                #expect(play.edits == prefix.count + 1, "\(move)")
                accepted += 1
            case .failure(let rejection):
                #expect(applied == nil, "\(move)")
                #expect(refusals.contains(rejection.reason), "\(move) \(rejection.reason)")
                #expect(play == base, "\(move)")
                refused += 1
            }
        }
        return (accepted, refused)
    }

    @Test func isSolvedEqualsPhysicalJudgementOnEverySetting() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let states: [MoireSetting] = Self.reachable(puzzle)
        #expect(states.count == 768)
        var solvedLines: [String] = []
        var mismatches: Int = 0
        for state in states {
            let physical: Bool = Self.isSolvedJudgement(Sky.physicalJudge(puzzle.level, state))
            let plainText: String = IndependentSky.judgement(puzzle.level, state)
            let plain: Bool = plainText.hasPrefix("solved:")
            if puzzle.isSolved(state) != physical || puzzle.isSolved(state) != plain {
                mismatches += 1
                Issue.record("isSolved differs at \(state.line)")
            }
            if puzzle.isSolved(state) { solvedLines.append(state.line) }
        }
        #expect(mismatches == 0)
        #expect(solvedLines == [Self.smallSolution])
        #expect(puzzle.isSolved(IndependentSky.setting(Self.smallSolution)))

        // The other levels with a judgement digest: reachable settings and solving settings (data-model, fixed
        // levels; `r03-g22-wide` has 491,520 settings and is left out).
        let levels: [Level] = [
            try Fixture.cxParity(), try Fixture.cxForbidden(), try Fixture.cxStrays(), try Fixture.pair(),
            try Fixture.trio(), try Fixture.quad(), try Fixture.locked(), try Fixture.tight(),
        ]
        let settings: [Int] = [16, 16, 16, 32, 960, 768, 40, 32]
        let solving: [Int] = [0, 0, 0, 2, 3, 2, 1, 2]
        for index in 0..<levels.count {
            let rules: Puzzle = Puzzle(level: levels[index])
            let all: [MoireSetting] = Self.reachable(rules)
            #expect(all.count == settings[index], "\(rules.level.id)")
            var count: Int = 0
            for state in all {
                let plain: Bool = IndependentSky.judgement(rules.level, state).hasPrefix("solved:")
                #expect(rules.isSolved(state) == plain, "\(rules.level.id) \(state.line)")
                if rules.isSolved(state) { count += 1 }
            }
            #expect(count == solving[index], "\(rules.level.id)")
        }

        // The three counterexamples never solve, physically or by the certificate.
        let impossibles: [Puzzle] = [
            Puzzle(level: try Fixture.cxParity()), Puzzle(level: try Fixture.cxForbidden()),
            Puzzle(level: try Fixture.cxStrays()),
        ]
        for rules in impossibles {
            #expect(rules.level.certifiedImpossible, "\(rules.level.id)")
            for state in Self.reachable(rules) {
                #expect(!rules.isSolved(state), "\(rules.level.id) \(state.line)")
                #expect(Sky.judge(rules.level, state) == .impossible, "\(rules.level.id) \(state.line)")
            }
        }
    }

    @Test func ownSearchCountsTwentyFourShortestSequences() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let result: ([MoireSetting: Int], [MoireSetting: Int]) = Self.distancesAndCounts(puzzle)
        #expect(result.0.count == 768)
        #expect(result.1.count == 768)
        let solution: MoireSetting = IndependentSky.setting(Self.smallSolution)
        #expect(solution.line == Self.smallSolution)
        #expect(result.0[solution] == 4)
        #expect(result.1[solution] == 24)
        #expect(IndependentSky.shortestCount(puzzle.level, to: solution) == 24)
        var farthest: Int = 0
        for value in result.0.values where value > farthest { farthest = value }
        #expect(farthest == 4)
        // Settings per distance 0 … 4 (four independent dials: l1 rotation 7 others, l1 offset 2, l2 rotation 7,
        // l2 offset 3).
        var perDistance: [Int] = Array(repeating: 0, count: 5)
        for value in result.0.values where value < 5 { perDistance[value] += 1 }
        let expected: [Int] = [1, 19, 125, 329, 294]
        #expect(perDistance == expected)
        var within: [Int] = []
        var running: Int = 0
        for count in perDistance {
            running += count
            within.append(running)
        }
        let expectedWithin: [Int] = [1, 20, 145, 474, 768]
        #expect(within == expectedWithin)
        // The independent reachability agrees on every distance.
        let plain: [MoireSetting: Int] = IndependentSky.reachable(puzzle.level)
        #expect(plain == result.0)
        // Every setting at distance k is reached by k! shortest sequences (one edit per changed dial, any order).
        let factorials: [Int] = [1, 1, 2, 6, 24]
        var wrongWays: Int = 0
        for (state, depth) in result.0 {
            let ways: Int = result.1[state] ?? 0
            if depth < 0 || depth > 4 || ways != factorials[depth] {
                wrongWays += 1
                Issue.record("\(state.line): depth \(depth), \(ways) sequences")
            }
        }
        #expect(wrongWays == 0)
        // The 24 shortest sequences counted directly: every order of the witness's four edits reaches the solution.
        var orders: Int = 0
        for first in 0..<4 {
            for second in 0..<4 where second != first {
                for third in 0..<4 where third != first && third != second {
                    let fourth: Int = 6 - first - second - third
                    var state: MoireSetting = puzzle.start
                    var legal: Bool = true
                    for index in [first, second, third, fourth] {
                        guard let next = puzzle.apply(Self.witness[index], to: state) else {
                            legal = false
                            break
                        }
                        state = next
                    }
                    if legal && state == solution { orders += 1 }
                }
            }
        }
        #expect(orders == 24)
        // The witness replays to the solution.
        var state: MoireSetting = puzzle.start
        for move in Self.witness {
            guard let next = puzzle.apply(move, to: state) else {
                Issue.record("witness move \(move) refused")
                return
            }
            state = next
        }
        #expect(state == solution)
        #expect(puzzle.isSolved(state))
        #expect(Sky.physicalJudge(puzzle.level, state) == .solved(strays: 2))
    }

    @Test func certifyGoalAtFourAndAtSix() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        // `.goal` with maxLength 4: the only solving setting, 4 edits away.
        let four: FairnessBudget = try FairnessBudget(maxLength: 4)
        let goal: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                 solution: Self.witness, uniqueness: .goal,
                                                                 budget: four)
        let goalCertificate: PuzzleCertificate = PuzzleValidator.certify(goal, rules: puzzle)
        #expect(goalCertificate.verdict == .valid)
        #expect(goalCertificate.isValid)
        #expect(goalCertificate.shortest == 4)
        #expect(goalCertificate.solvedStates == 1)
        #expect(goalCertificate.shortestPaths == 2)
        #expect(goalCertificate.maxBranching == 19)
        // `.goal` with maxLength 6 (the budget): still valid, the one solving setting is the only one reachable.
        let six: FairnessBudget = try FairnessBudget(maxLength: 6)
        let goalSix: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: Self.witness, uniqueness: .goal,
                                                                    budget: six)
        let sixCertificate: PuzzleCertificate = PuzzleValidator.certify(goalSix, rules: puzzle)
        #expect(sixCertificate.verdict == .valid)
        #expect(sixCertificate.isValid)
        #expect(sixCertificate.shortest == 4)
        #expect(sixCertificate.solvedStates == 1)
        #expect(sixCertificate.shortestPaths == 2)
        #expect(sixCertificate.maxBranching == 19)
        // The model gives 768 at both lengths (file header); read from the first host run and compared there.
        let exploredFour: Int = goalCertificate.explored
        let exploredSix: Int = sixCertificate.explored
        let fourAgrees: String = exploredFour == Self.modelExplored ? "agrees" : "DIFFERS, trace it"
        let sixAgrees: String = exploredSix == Self.modelExplored ? "agrees" : "DIFFERS, trace it"
        print("MoireObservatoryPuzzleTests explored at maxLength 4: \(exploredFour) (model 768, \(fourAgrees))")
        print("MoireObservatoryPuzzleTests explored at maxLength 6: \(exploredSix) (model 768, \(sixAgrees))")
        checkPin("explored-4", String(exploredFour), Self.pinnedExploredFour)
        checkPin("explored-6", String(exploredSix), Self.pinnedExploredSix)
        #expect(exploredFour <= Self.modelExplored)
        #expect(exploredSix <= Self.modelExplored)
        #expect(exploredFour <= exploredSix)
        // `.solution` never holds: 24 shortest sequences.
        let unique: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: Self.witness, uniqueness: .solution,
                                                                   budget: four)
        let notUnique: PuzzleCertificate = PuzzleValidator.certify(unique, rules: puzzle)
        #expect(notUnique.verdict == .notUnique)
        #expect(notUnique.shortest == 4)
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSolvingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 6)
        // Layers outside the sky's layers, the locked l0, values outside the dial and unchanged values are not moves
        // of the start.
        let illegal: [MoireDialEdit] = [
            Self.rot(3, 0), Self.rot(-1, 0), Self.rot(0, 0), Self.rot(1, 8), Self.off(1, 3), Self.rot(1, 7),
        ]
        for move in illegal {
            var solution: [MoireDialEdit] = [move]
            for step in Self.witness { solution.append(step) }
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: solution, budget: budget)
            #expect(PuzzleValidator.certify(level, rules: puzzle).verdict == .illegalMove(0), "\(move)")
        }
        // A locked layer is not a move of `r03-g22-locked`.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: locked.rulesID, start: locked.start,
                                                                        solution: [Self.off(1, 1)], budget: budget)
        #expect(PuzzleValidator.certify(lockedLevel, rules: locked).verdict == .illegalMove(0))
        // Three of the four witness edits do not solve; neither does the empty witness.
        let partial: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: Array(Self.witness.prefix(3)),
                                                                    uniqueness: .goal, budget: budget)
        #expect(PuzzleValidator.certify(partial, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
        // Counterexample 1 certifies no witness: l0 never lights (2, 2).
        let parity: Puzzle = Puzzle(level: try Fixture.cxParity())
        let parityMoves: [MoireDialEdit] = [
            Self.rot(1, 0), Self.rot(1, 1), Self.rot(1, 2), Self.rot(1, 4), Self.rot(1, 5), Self.rot(1, 6),
            Self.rot(1, 7), Self.off(1, 0),
        ]
        #expect(parity.moves(in: parity.start) == parityMoves)
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: parity.rulesID, start: parity.start,
                                                                    solution: [Self.off(1, 0)], budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: parity).verdict == .notSolved)
    }
}
