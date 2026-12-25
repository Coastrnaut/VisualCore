// PuzzleWalkTests — feature R03-G12-03 T-R03G1203-006 (clarification 7; contracts/grid-symmetry-walk.md). The
// shared seeded walk over game-free toy `PuzzleRules` (a counter on a line 0 … 4, a counter on a ring of 5, a
// two-state toggle): ranges, determinism, no step back to the state before the last move, dead ends, replay, and one
// draw per step against a reference walk rebuilt in the test.
import Testing
@testable import VisualCoreSimulation

/// Toy rules: a counter on the line 0 … 4; the listed moves are +1 and −1 everywhere, `apply` refuses a move that
/// would leave the line.
private struct WalkLineRules: PuzzleRules {
    var rulesID: String { "walk-line" }

    func moves(in state: Int) -> [Int] { [1, -1] }

    func apply(_ move: Int, to state: Int) -> Int? {
        guard move == 1 || move == -1 else { return nil }
        let next: Int = state + move
        return next >= 0 && next <= 4 ? next : nil
    }

    func isSolved(_ state: Int) -> Bool { state == 4 }
}

/// Toy rules: a counter on a ring of 5 states with moves +1, −1 and +2 (modulo 5), so every state has a move that
/// does not return to the state before the last move.
private struct WalkRingRules: PuzzleRules {
    var rulesID: String { "walk-ring" }

    func moves(in state: Int) -> [Int] { [1, -1, 2] }

    func apply(_ move: Int, to state: Int) -> Int? {
        guard move == 1 || move == -1 || move == 2, state >= 0, state < 5 else { return nil }
        return ((state + move) % 5 + 5) % 5
    }

    func isSolved(_ state: Int) -> Bool { state == 0 }
}

/// Toy rules: a two-state toggle (0 and 1) with one move, 1, that flips the state.
private struct WalkToggleRules: PuzzleRules {
    var rulesID: String { "walk-toggle" }

    func moves(in state: Int) -> [Int] { [1] }

    func apply(_ move: Int, to state: Int) -> Int? {
        guard move == 1, state == 0 || state == 1 else { return nil }
        return 1 - state
    }

    func isSolved(_ state: Int) -> Bool { state == 1 }
}

/// Fixed seeds for the loops below.
private let walkSeeds: [UInt64] = [1, 2, 3, 7, 42, 1_234, 99_991, 314_159, 2_718_281, 161_803_398]

/// The states a walk visits: `start`, then the state after each move (nil if a move is refused).
private func walkStates<Rules: PuzzleRules>(_ rules: Rules, _ moves: [Rules.Move],
                                            from start: Rules.State) -> [Rules.State]? {
    var states: [Rules.State] = [start]
    var state: Rules.State = start
    for move in moves {
        guard let next: Rules.State = rules.apply(move, to: state) else { return nil }
        states.append(next)
        state = next
    }
    return states
}

/// A reference walk written independently of `PuzzleWalk`: the moves and the kept-move count of every step.
private func walkReference<Rules: PuzzleRules>(_ rules: Rules, from start: Rules.State, steps: Int,
                                               random: inout SeededRandom) -> (moves: [Rules.Move], counts: [Int])? {
    if steps < 0 { return nil }
    var moves: [Rules.Move] = []
    var counts: [Int] = []
    var before: Rules.State? = nil
    var state: Rules.State = start
    var step: Int = 0
    while step < steps {
        let listed: [Rules.Move] = rules.moves(in: state)
        let kept: [Rules.Move] = listed.filter { (move: Rules.Move) -> Bool in
            guard let next: Rules.State = rules.apply(move, to: state) else { return false }
            return before == nil || next != before
        }
        if kept.isEmpty { return nil }
        counts.append(kept.count)
        let move: Rules.Move = kept[random.int(0 ... kept.count - 1)]
        moves.append(move)
        before = state
        state = rules.apply(move, to: state)!
        step += 1
    }
    return (moves: moves, counts: counts)
}

@Suite("PuzzleWalk")
struct PuzzleWalkTests {
    @Test("negative steps give nil without drawing")
    func negativeSteps() {
        for seed in walkSeeds {
            var random: SeededRandom = SeededRandom(seed: seed)
            let untouched: SeededRandom = random
            #expect(PuzzleWalk.walk(WalkRingRules(), from: 0, steps: -1, random: &random) == nil)
            #expect(PuzzleWalk.walk(WalkLineRules(), from: 2, steps: -5, random: &random) == nil)
            #expect(random == untouched)
        }
    }

    @Test("zero steps give an empty walk without drawing")
    func zeroSteps() {
        for seed in walkSeeds {
            var random: SeededRandom = SeededRandom(seed: seed)
            let untouched: SeededRandom = random
            #expect(PuzzleWalk.walk(WalkRingRules(), from: 3, steps: 0, random: &random) == [])
            #expect(PuzzleWalk.walk(WalkToggleRules(), from: 0, steps: 0, random: &random) == [])
            #expect(random == untouched)
        }
    }

    @Test("the same seed gives the same walk and leaves the same random state")
    func sameSeedSameWalk() {
        for seed in walkSeeds {
            var first: SeededRandom = SeededRandom(seed: seed)
            var second: SeededRandom = SeededRandom(seed: seed)
            let a: [Int]? = PuzzleWalk.walk(WalkRingRules(), from: 0, steps: 50, random: &first)
            let b: [Int]? = PuzzleWalk.walk(WalkRingRules(), from: 0, steps: 50, random: &second)
            #expect(a != nil)
            #expect(a == b)
            #expect(first == second)
        }
    }

    @Test("no step returns to the state before the last move while another move exists")
    func noStepBack() throws {
        let rules: WalkRingRules = WalkRingRules()
        for seed in walkSeeds {
            var random: SeededRandom = SeededRandom(seed: seed)
            let moves: [Int] = try #require(PuzzleWalk.walk(rules, from: 0, steps: 50, random: &random))
            #expect(moves.count == 50)
            let states: [Int] = try #require(walkStates(rules, moves, from: 0))
            for index in 2 ..< states.count {
                #expect(states[index] != states[index - 2], "seed \(seed) step \(index)")
            }
        }
    }

    @Test("the line walk is forced to its end and then has no move")
    func lineDeadEnd() {
        let rules: WalkLineRules = WalkLineRules()
        for seed in walkSeeds {
            var random: SeededRandom = SeededRandom(seed: seed)
            #expect(PuzzleWalk.walk(rules, from: 0, steps: 4, random: &random) == [1, 1, 1, 1])
            var again: SeededRandom = SeededRandom(seed: seed)
            #expect(PuzzleWalk.walk(rules, from: 0, steps: 5, random: &again) == nil)
        }
    }

    @Test("the toggle walks one step and has no second step")
    func toggle() {
        let rules: WalkToggleRules = WalkToggleRules()
        for seed in walkSeeds {
            var one: SeededRandom = SeededRandom(seed: seed)
            #expect(PuzzleWalk.walk(rules, from: 0, steps: 1, random: &one) == [1])
            var two: SeededRandom = SeededRandom(seed: seed)
            #expect(PuzzleWalk.walk(rules, from: 0, steps: 2, random: &two) == nil)
        }
    }

    @Test("every walk replays through PuzzleReplay")
    func everyWalkReplays() {
        var walks: Int = 0
        for seed in walkSeeds {
            for steps in 0 ... 12 {
                var ringRandom: SeededRandom = SeededRandom(seed: seed)
                if let moves: [Int] = PuzzleWalk.walk(WalkRingRules(), from: 1, steps: steps, random: &ringRandom) {
                    #expect(moves.count == steps)
                    #expect(PuzzleReplay.replayed(WalkRingRules(), moves: moves, from: 1) != nil)
                    walks += 1
                }
                var lineRandom: SeededRandom = SeededRandom(seed: seed)
                if let moves: [Int] = PuzzleWalk.walk(WalkLineRules(), from: 2, steps: steps, random: &lineRandom) {
                    #expect(moves.count == steps)
                    #expect(PuzzleReplay.replayed(WalkLineRules(), moves: moves, from: 2) != nil)
                    walks += 1
                }
            }
        }
        #expect(walks >= walkSeeds.count * 13)
    }

    @Test("one draw per step: the walk matches a reference walk and its random state")
    func oneDrawPerStep() throws {
        for seed in walkSeeds {
            for steps in [1, 5, 50] {
                var random: SeededRandom = SeededRandom(seed: seed)
                var referenceRandom: SeededRandom = SeededRandom(seed: seed)
                let moves: [Int]? = PuzzleWalk.walk(WalkRingRules(), from: 0, steps: steps, random: &random)
                let reference = try #require(walkReference(WalkRingRules(), from: 0, steps: steps,
                                                           random: &referenceRandom))
                #expect(moves == reference.moves)
                #expect(random == referenceRandom)
                #expect(reference.counts.count == steps)
                var replay: SeededRandom = SeededRandom(seed: seed)
                for count in reference.counts { _ = replay.int(0 ... count - 1) }
                #expect(random == replay)
            }
        }
    }
}
