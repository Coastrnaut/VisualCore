// ColorAlchemySpiresPuzzleTests — feature R03-G05-01 T-R03G0501-013 (agent C) (FR-R03G0501-010; User Story 5;
// SC-R03G0501-006; spec decision "Puzzle contract"; contracts/color-alchemy-spires-core.md; implement-log I1). Color
// Alchemy Spires as a puzzle contract: the rules id; the moves in their fixed order (buildable plinths in row-major
// order, each a place of every kind in kind order and then a lift), the same list on every board; `apply` returns nil
// for no disc of that kind left, a full stack, a lift from an empty stack, a move off a plinth or an unknown kind, and
// for a state that is not a board of the level; every listed move equals the play's place or lift; `isSolved` equals
// the field's judgement and an explicit recomputation on every one of the 9 reachable states of the small level; and
// `PuzzleValidator.certify` gives `valid` with shortest 3 on that level (under every promise), refuses a stated
// solution that does not solve and names an illegal move.
//
// The small level (`SpirePuzzleFixture.small`): 2 × 2, 3 heights, c0 a plinth and c1 … c3 rocks; tray kind 0 δ 1 × 2,
// kind 1 δ 5 × 1; one beam along row 0 at height 2, from hue 0 to hue 5. Only c0 can hold discs, so a board is one
// stack of at most two kind-0 discs and one kind-1 disc: the 9 stacks [], [0], [1], [0, 0], [0, 1], [1, 0], [0, 0, 1],
// [0, 1, 0], [1, 0, 0]. The beam is turned only by a disc at height 2, so it needs a stack of three; it arrives with
// 0 + δ of the top disc: 5 only for [0, 0, 1], 1 for [0, 1, 0] and [1, 0, 0], 0 otherwise. No neighbour holds a disc,
// so nothing conflicts. The single solved board is [0, 0, 1]; every move changes the stack height by one, so it needs
// at least 3 moves from the empty start, and place 0, place 0, place 1 is the only path of 3 (the start is unsolved).
// The certification search discovers all 9 boards, each with 3 moves (place 0, place 1, lift).
// The script level of `ColorAlchemySpiresPlayTests` (plinths c0, c1, c4, c5; 3 kinds) proves the move order.
// Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorAlchemySpiresCore

/// The fixture levels of the puzzle tests (see the file header of `ColorAlchemySpiresPuzzleTests`).
enum SpirePuzzleFixture {
    typealias Base = SpirePlayFixture

    /// The small level with the given id.
    static func small(id: String) throws -> ColorAlchemySpiresLevel {
        let cells: [SpireCell] = [Base.plinth, Base.rock, Base.rock, Base.rock]
        let tray: [DiscKind] = [DiscKind(transfer: 1, count: 2), DiscKind(transfer: 5, count: 1)]
        return try ColorAlchemySpiresLevel(id: id, rows: 2, columns: 2, heights: 3, cells: cells, tray: tray,
                                           beams: [Base.beam(.row, 0, 2, 0, 5)], budget: 10)
    }

    /// The small level's board with `stack` on c0.
    static func board(_ stack: [Int]) -> SpireStacks {
        SpireStacks(cells: [stack, [], [], []])
    }

    /// The 9 stacks c0 can hold (file header).
    static let stacks: [[Int]] = [[], [0], [1], [0, 0], [0, 1], [1, 0], [0, 0, 1], [0, 1, 0], [1, 0, 0]]
}

@Suite struct ColorAlchemySpiresPuzzleTests {
    typealias Puzzle = ColorAlchemySpiresPuzzle
    typealias Level = ColorAlchemySpiresLevel
    typealias Fixture = SpirePuzzleFixture

    /// The rules of the small level.
    static func puzzle(id: String = "spires-puzzle-small") throws -> Puzzle {
        Puzzle(level: try Fixture.small(id: id))
    }

    /// The rules of the play tests' script level.
    static func scriptPuzzle(id: String) throws -> Puzzle {
        Puzzle(level: try SpirePlayFixture.scriptLevel(id: id))
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = try Self.puzzle()
        #expect(puzzle.rulesID == "r03-g05-color-alchemy-spires")
        #expect(puzzle.start == Fixture.board([]))
        #expect(puzzle.start == puzzle.level.startStacks)
        #expect(!puzzle.isSolved(puzzle.start))
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = try Self.puzzle()
        let smallMoves: [SpireMove] = [.place(cell: 0, kind: 0), .place(cell: 0, kind: 1), .lift(cell: 0)]
        for stack in Fixture.stacks {
            #expect(small.moves(in: Fixture.board(stack)) == smallMoves, "stack \(stack)")
        }
        #expect(small.moves(in: SpireStacks(cells: [[]])).isEmpty)

        let script: Puzzle = try Self.scriptPuzzle(id: "spires-puzzle-order")
        var expected: [SpireMove] = []
        let plinths: [Int] = [0, 1, 4, 5]
        for cell in plinths {
            for kind in 0..<3 { expected.append(.place(cell: cell, kind: kind)) }
            expected.append(.lift(cell: cell))
        }
        #expect(script.moves(in: script.start) == expected)
        let built: SpireStacks = SpirePlayFixture.board(script.level, [0, 0, 1], [2], [], [1])
        #expect(script.moves(in: built) == expected)
        #expect(script.moves(in: script.start) == ColorAlchemySpiresField.moves(script.level))
    }

    @Test func applyRefusesIllegalMovesAndInvalidStates() throws {
        let puzzle: Puzzle = try Self.scriptPuzzle(id: "spires-puzzle-refuse")
        let level: Level = puzzle.level
        let start: SpireStacks = puzzle.start
        let noneLeft: SpireStacks = SpirePlayFixture.board(level, [0, 0], [], [], [])
        let full: SpireStacks = SpirePlayFixture.board(level, [0, 0, 1], [], [], [])
        let moves: [SpireMove] = [
            .place(cell: 1, kind: 0), .place(cell: 0, kind: 1), .lift(cell: 1), .place(cell: 2, kind: 0),
            .lift(cell: 2), .place(cell: 3, kind: 0), .lift(cell: 3), .place(cell: 0, kind: 3),
            .place(cell: 0, kind: -1), .place(cell: 6, kind: 0), .place(cell: -1, kind: 0), .lift(cell: 6),
        ]
        let states: [SpireStacks] = [noneLeft, full, start, start, start, start, start, start, start, start, start,
                                     start]
        #expect(moves.count == states.count)
        for index in 0..<moves.count {
            #expect(puzzle.apply(moves[index], to: states[index]) == nil, "case \(index)")
        }
        #expect(puzzle.apply(.place(cell: 1, kind: 1), to: noneLeft) != nil)
        #expect(puzzle.apply(.lift(cell: 0), to: full) == SpirePlayFixture.board(level, [0, 0], [], [], []))

        var rockDisc: SpireStacks = start
        rockDisc.cells[2] = [0]
        var fixedChanged: SpireStacks = start
        fixedChanged.cells[3] = [2, 0]
        var fixedLifted: SpireStacks = start
        fixedLifted.cells[3] = []
        let invalid: [SpireStacks] = [
            SpireStacks(cells: []), SpireStacks(cells: [[], [], [], [], []]), rockDisc, fixedChanged, fixedLifted,
            SpirePlayFixture.board(level, [0, 0, 1, 1], [], [], []), SpirePlayFixture.board(level, [3], [], [], []),
            SpirePlayFixture.board(level, [-1], [], [], []), SpirePlayFixture.board(level, [0], [0], [0], []),
            SpirePlayFixture.board(level, [2], [], [], [2]),
        ]
        for index in 0..<invalid.count {
            let state: SpireStacks = invalid[index]
            #expect(!puzzle.isBoard(state), "invalid \(index)")
            #expect(puzzle.apply(.place(cell: 5, kind: 1), to: state) == nil, "invalid \(index)")
            #expect(!puzzle.isSolved(state), "invalid \(index)")
        }
        #expect(puzzle.isBoard(start))
        #expect(puzzle.isBoard(full))
    }

    @Test func movesMatchPlayPlacesAndLifts() throws {
        let level: Level = try SpirePlayFixture.scriptLevel(id: "spires-puzzle-play", budget: 50)
        let puzzle: Puzzle = Puzzle(level: level)
        let prefixes: [[ColorAlchemySpiresAction]] = [
            [],
            [.place(cell: 0, kind: 0, tick: 0), .place(cell: 0, kind: 0, tick: 0), .place(cell: 0, kind: 1, tick: 0)],
            [.place(cell: 4, kind: 2, tick: 0), .place(cell: 5, kind: 1, tick: 0)],
        ]
        for prefix in prefixes {
            var base: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: level)
            for action in prefix { _ = base.apply(action) }
            let state: SpireStacks = base.state.stacks
            for move in puzzle.moves(in: state) {
                var play: ColorAlchemySpiresPlay = base
                let action: ColorAlchemySpiresAction
                switch move {
                case .place(let cell, let kind): action = .place(cell: cell, kind: kind, tick: 0)
                case .lift(let cell): action = .lift(cell: cell, tick: 0)
                }
                let result: Result<ColorAlchemySpiresState, ActionRejected> = play.apply(action)
                let ruled: SpireStacks? = puzzle.apply(move, to: state)
                let accepted: ColorAlchemySpiresState? = try? result.get()
                #expect(accepted?.stacks == ruled, "prefix \(prefix.count) move \(move)")
                #expect((accepted == nil) == (ruled == nil), "prefix \(prefix.count) move \(move)")
            }
        }
    }

    @Test func isSolvedEqualsJudgementOnEveryReachableState() throws {
        let puzzle: Puzzle = try Self.puzzle()
        var seen: Set<SpireStacks> = [puzzle.start]
        var queue: [SpireStacks] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: SpireStacks = queue[head]
            head += 1
            for move in puzzle.moves(in: state) {
                guard let next = puzzle.apply(move, to: state) else { continue }
                if !seen.contains(next) {
                    seen.insert(next)
                    queue.append(next)
                }
            }
        }
        var expectedStates: Set<SpireStacks> = []
        for stack in Fixture.stacks { expectedStates.insert(Fixture.board(stack)) }
        #expect(seen == expectedStates)
        #expect(queue.count == 9)
        var solved: [SpireStacks] = []
        for state in queue {
            let judged: Bool = ColorAlchemySpiresField.judge(puzzle.level, stacks: state).isSolved
            let ruled: Bool = puzzle.isSolved(state)
            let stack: [Int] = state.cells[0]
            let arrival: Int = stack.count == 3 ? puzzle.level.tray[stack[2]].transfer % 12 : 0
            let explicit: Bool = arrival == 5
            #expect(ruled == judged, "state \(state)")
            #expect(ruled == explicit, "state \(state)")
            #expect(SpireRecompute.arrivals(puzzle.level, state) == [arrival], "state \(state)")
            if ruled { solved.append(state) }
        }
        #expect(solved == [Fixture.board([0, 0, 1])])
    }

    @Test func certifyValidWithShortestThree() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let solution: [SpireMove] = [.place(cell: 0, kind: 0), .place(cell: 0, kind: 0), .place(cell: 0, kind: 1)]
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        let promises: [PuzzleUniqueness] = [.none, .goal, .solution]
        for promise in promises {
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: solution, uniqueness: promise,
                                                                      budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
            #expect(certificate.verdict == .valid, "promise \(promise)")
            #expect(certificate.isValid, "promise \(promise)")
            #expect(certificate.shortest == 3, "promise \(promise)")
            #expect(certificate.solvedStates == 1, "promise \(promise)")
            #expect(certificate.shortestPaths == 1, "promise \(promise)")
            #expect(certificate.maxBranching == 3, "promise \(promise)")
            #expect(certificate.explored == 9, "promise \(promise)")
        }
    }

    @Test func certifyRefusesNonSolvingSolution() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        // [0, 1, 0]: the beam meets δ 1 at height 2 and arrives with hue 1, not 5.
        let solution: [SpireMove] = [.place(cell: 0, kind: 0), .place(cell: 0, kind: 1), .place(cell: 0, kind: 0)]
        let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: solution, budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(level, rules: puzzle)
        #expect(certificate.verdict == .notSolved)
        #expect(!certificate.isValid)
    }

    @Test func certifyNamesAnIllegalMove() throws {
        let puzzle: Puzzle = try Self.puzzle()
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: 4)
        let place0: SpireMove = .place(cell: 0, kind: 0)
        let place1: SpireMove = .place(cell: 0, kind: 1)
        let lifted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: [.lift(cell: 0), place0, place0, place1],
                                                                   budget: budget)
        #expect(PuzzleValidator.certify(lifted, rules: puzzle).verdict == .illegalMove(0))
        let rock: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                solution: [place0, .place(cell: 1, kind: 0)],
                                                                budget: budget)
        #expect(PuzzleValidator.certify(rock, rules: puzzle).verdict == .illegalMove(1))
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                 solution: [place0, place0, place0, place1],
                                                                 budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .illegalMove(2))
    }
}
