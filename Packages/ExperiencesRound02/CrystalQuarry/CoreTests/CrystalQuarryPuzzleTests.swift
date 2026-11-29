// CrystalQuarryPuzzleTests — feature 531 (R02-G24-01) T-R02G2401-005 (research R15). The R02-F23 puzzle contract of
// Crystal Quarry: the rules id and the start position; the fixture's winning plan, reached move by move, is solved and
// the start is not; the legal moves in the order of research R15 (splits for each plane of the cleavage set in
// ascending order and each piece in ascending name, then lifts by piece name), compared with an independent
// enumeration written from data-model.md's action rules; at most 612 moves; none with the budget spent; refused moves
// give nil; determinism and coding; and agreement with the play on 200 seeded walks (seed 2_531 + quarter, four
// quarters of 50): every move applied through the puzzle gives the plan and actions spent the play reaches with
// `select(plane)` when needed and `split(cell)`, or `lift(cell)`; a move the puzzle refuses the play refuses without a
// change of plan; refused moves are never listed; and the goal test equals the play's commit outcome. Explicit types,
// plain loops.
import Foundation
import Testing
import VisualCoreSimulation
@testable import CrystalQuarryCore

@Suite struct CrystalQuarryPuzzleTests {
    typealias Puzzle = CrystalQuarryPuzzle
    typealias Position = CrystalQuarryPuzzle.Position
    typealias Move = CrystalQuarryMove
    typealias Action = CrystalQuarryAction
    typealias Level = CrystalQuarryLevel
    typealias Cell = CrystalQuarryCell
    typealias Plane = CrystalQuarryPlane
    typealias Split = CrystalQuarrySplit
    typealias Plan = CrystalQuarryPlan
    typealias Rock = CrystalQuarryRock
    typealias Play = CrystalQuarryPlay

    /// The fixtures of the feature seed used here.
    static let fixtures: [CrystalQuarryFixture] = CrystalQuarryFixture.all(count: 40)

    /// The piece names of `plan` in ascending (row, column), sorted by hand.
    static func names(_ level: Level, plan: Plan) -> [Cell] {
        let pieces: [[Cell]] = Rock.pieces(level, splits: plan.splits)
        var names: [Cell] = []
        for line in pieces {
            for name in line where !names.contains(name) { names.append(name) }
        }
        names.sort { (p: Cell, q: Cell) -> Bool in p.row != q.row ? p.row < q.row : p.column < q.column }
        return names
    }

    /// The cleavage set in ascending (direction, offset), sorted by hand.
    static func planes(_ level: Level) -> [Plane] {
        var planes: [Plane] = level.planes
        planes.sort { (p: Plane, q: Plane) -> Bool in
            p.direction.rawValue != q.direction.rawValue ? p.direction.rawValue < q.direction.rawValue
                : p.offset < q.offset
        }
        return planes
    }

    /// Whether the piece named `name` lies in a bedrock chunk.
    static func isBedrock(_ name: Cell, level: Level, chunks: [[Int]]) -> Bool {
        level.bedrock.contains(chunks[name.row][name.column])
    }

    /// An independent enumeration of the legal moves, checked here by hand from data-model.md's action rules.
    static func handMoves(_ state: Position, level: Level) -> [Move] {
        guard state.actionsSpent >= 0 && state.actionsSpent < level.budget else { return [] }
        let plan: Plan = state.plan
        let chunks: [[Int]] = Rock.chunks(level)
        let pieces: [[Cell]] = Rock.pieces(level, splits: plan.splits)
        let names: [Cell] = Self.names(level, plan: plan)
        var moves: [Move] = []
        for plane in Self.planes(level) {
            for name in names {
                if isBedrock(name, level: level, chunks: chunks) || plan.lifts.contains(name) { continue }
                if plan.splits.contains(Split(piece: name, plane: plane)) { continue }
                var low: Int = 0
                var high: Int = 0
                for row in 0..<level.height {
                    for column in 0..<level.width where pieces[row][column] == name {
                        if plane.isLow(Cell(column: column, row: row)) { low += 1 } else { high += 1 }
                    }
                }
                if low > 0 && high > 0 { moves.append(.split(name, plane)) }
            }
        }
        for name in names where !isBedrock(name, level: level, chunks: chunks) && !plan.lifts.contains(name) {
            moves.append(.lift(name))
        }
        return moves
    }

    /// The R15 rank of a move: (group, plane index, piece key); group 0 split, 1 lift.
    static func rank(_ move: Move, level: Level, planes: [Plane]) -> (Int, Int, Int) {
        switch move {
        case .split(let cell, let plane):
            return (0, planes.firstIndex(of: plane) ?? planes.count, cell.row * level.width + cell.column)
        case .lift(let cell):
            return (1, 0, cell.row * level.width + cell.column)
        }
    }

    /// Whether `moves` follow the order of research R15 strictly.
    static func inOrder(_ moves: [Move], level: Level) -> Bool {
        let planes: [Plane] = Self.planes(level)
        var index: Int = 1
        while index < moves.count {
            let p: (Int, Int, Int) = rank(moves[index - 1], level: level, planes: planes)
            let q: (Int, Int, Int) = rank(moves[index], level: level, planes: planes)
            let less: Bool = p.0 < q.0 || (p.0 == q.0 && (p.1 < q.1 || (p.1 == q.1 && p.2 < q.2)))
            if !less { return false }
            index += 1
        }
        return true
    }

    /// A random move, legal or not: cells just off the lattice included, planes of the set or arbitrary planes.
    /// `move` with its cell replaced by the name of the piece holding it after `plan`'s splits (a move may name any
    /// cell of a piece, as the play allows; the legal list names pieces by their first cell); unchanged off the lattice.
    static func named(_ move: Move, level: Level, plan: CrystalQuarryPlan) -> Move {
        let pieces: [[CrystalQuarryCell]] = CrystalQuarryRock.pieces(level, splits: plan.splits)
        switch move {
        case .split(let cell, let plane):
            guard let name = CrystalQuarryRock.name(of: cell, in: pieces) else { return move }
            return .split(name, plane)
        case .lift(let cell):
            guard let name = CrystalQuarryRock.name(of: cell, in: pieces) else { return move }
            return .lift(name)
        }
    }

    static func randomMove(_ random: inout SeededRandom, level: Level) -> Move {
        let cell = Cell(column: random.int(-1...level.width), row: random.int(-1...level.height))
        if random.int(0...1) == 0 { return .lift(cell) }
        let plane: Plane
        if random.int(0...2) > 0 {
            plane = level.planes[random.int(0...(level.planes.count - 1))]
        } else {
            let direction: CrystalQuarryCleavage = CrystalQuarryCleavage(rawValue: random.int(0...3)) ?? .horizontal
            plane = Plane(direction: direction, offset: random.int(-2...(level.width + level.height + 2)))
        }
        return .split(cell, plane)
    }

    /// A play of `level` in stage `playing`.
    static func playing(_ level: Level) throws -> Play {
        var play = Play(level: level)
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        return play
    }

    /// `play` after the play actions that stand for `move` (a `select` of the move's plane when it is not selected,
    /// then the split; or the lift), or nil when the play refuses any of them.
    static func played(_ move: Move, on play: Play) -> Play? {
        var trial: Play = play
        switch move {
        case .split(let cell, let plane):
            if trial.selected != plane {
                if (try? trial.apply(.select(plane), expecting: trial.fingerprint)) == nil { return nil }
            }
            if (try? trial.apply(.split(cell), expecting: trial.fingerprint)) == nil { return nil }
        case .lift(let cell):
            if (try? trial.apply(.lift(cell), expecting: trial.fingerprint)) == nil { return nil }
        }
        return trial
    }

    /// The puzzle moves that reach `plan` from the start: its splits in plan order, then its lifts by name.
    static func moves(reaching plan: Plan) -> [Move] {
        var moves: [Move] = []
        for split in plan.splits { moves.append(.split(split.piece, split.plane)) }
        for lift in plan.lifts { moves.append(.lift(lift)) }
        return moves
    }

    @Test func rulesIDStartAndGoal() throws {
        #expect(Self.fixtures.count >= 20)
        let fixture: CrystalQuarryFixture = Self.fixtures[0]
        let puzzle = Puzzle(level: fixture.level)
        #expect(puzzle.rulesID == "r02-g24-crystal-quarry")
        #expect(puzzle.initialState == Position(plan: fixture.level.start, actionsSpent: 0))
        #expect(puzzle.initialState.plan.splits.isEmpty && puzzle.initialState.plan.lifts.isEmpty)
        for fixture in Self.fixtures {
            let rules = Puzzle(level: fixture.level)
            #expect(!rules.isSolved(rules.initialState))
            #expect(rules.isSolved(Position(plan: fixture.winning, actionsSpent: 0)))
        }
    }

    @Test func winningPlanReachesAGoalInOrder() throws {
        for fixture in Self.fixtures {
            let level: Level = fixture.level
            let rules = Puzzle(level: level)
            var state: Position = rules.initialState
            for move in Self.moves(reaching: fixture.winning) {
                let legal: [Move] = rules.moves(in: state)
                #expect(legal == Self.handMoves(state, level: level))
                #expect(Self.inOrder(legal, level: level))
                #expect(legal.count <= 612)
                #expect(legal.count <= (level.planes.count + 1) * Self.names(level, plan: state.plan).count)
                #expect(legal.contains(move), "\(move)")
                guard let next = rules.apply(move, to: state) else {
                    Issue.record("winning move refused: \(move)")
                    break
                }
                #expect(next.actionsSpent == state.actionsSpent + 1)
                state = next
            }
            #expect(state.plan == fixture.winning && state.actionsSpent == fixture.winningActions)
            #expect(rules.isSolved(state))
            // With splits and lifts present the list still matches and keeps its order; lifted pieces never appear.
            let legal: [Move] = rules.moves(in: state)
            #expect(legal == Self.handMoves(state, level: level) && Self.inOrder(legal, level: level))
            for lift in state.plan.lifts {
                #expect(!legal.contains(.lift(lift)))
                #expect(rules.apply(.lift(lift), to: state) == nil)
            }
            // A repeated split is refused.
            if let first = fixture.winning.splits.first {
                let once: Position? = rules.apply(.split(first.piece, first.plane), to: rules.initialState)
                if let once {
                    #expect(rules.apply(.split(first.piece, first.plane), to: once) == nil)
                }
            }
        }
    }

    @Test func refusalsAndSpentBudget() throws {
        for fixture in Self.fixtures {
            let level: Level = fixture.level
            let rules = Puzzle(level: level)
            let start: Position = rules.initialState
            let plane: Plane = level.planes[0]
            let inside = Cell(column: 0, row: 0)
            // A spent budget lists nothing and refuses everything; so does a negative count.
            let spent = Position(plan: level.start, actionsSpent: level.budget)
            #expect(rules.moves(in: spent).isEmpty)
            #expect(rules.apply(.lift(inside), to: spent) == nil)
            #expect(rules.apply(.split(inside, plane), to: spent) == nil)
            #expect(rules.moves(in: Position(plan: level.start, actionsSpent: -1)).isEmpty)
            // Cells off the lattice are refused.
            #expect(rules.apply(.lift(Cell(column: -1, row: 0)), to: start) == nil)
            #expect(rules.apply(.split(Cell(column: level.width, row: 0), plane), to: start) == nil)
            #expect(rules.apply(.split(Cell(column: 0, row: level.height), plane), to: start) == nil)
            // A plane outside the cleavage set is refused for every cell.
            let outside = Plane(direction: .horizontal, offset: -7)
            #expect(!level.planes.contains(outside))
            for row in 0..<level.height {
                for column in 0..<level.width {
                    #expect(rules.apply(.split(Cell(column: column, row: row), outside), to: start) == nil)
                }
            }
            // Bedrock pieces are never split or lifted.
            let chunks: [[Int]] = Rock.chunks(level)
            for row in 0..<level.height {
                for column in 0..<level.width {
                    let cell = Cell(column: column, row: row)
                    if !level.bedrock.contains(chunks[row][column]) { continue }
                    #expect(rules.apply(.lift(cell), to: start) == nil)
                    #expect(rules.apply(.split(cell, plane), to: start) == nil)
                }
            }
        }
    }

    @Test func orderingIsDeterministicAndCodable() throws {
        for fixture in Self.fixtures.prefix(10) {
            let first = Puzzle(level: fixture.level)
            let second = Puzzle(level: fixture.level)
            let state: Position = first.initialState
            let a: [Move] = first.moves(in: state)
            let b: [Move] = first.moves(in: state)
            let c: [Move] = second.moves(in: state)
            #expect(a == b && a == c)
            #expect(Self.inOrder(a, level: fixture.level))
            let encodedState: Data = try JSONEncoder().encode(state)
            #expect(try JSONDecoder().decode(Position.self, from: encodedState) == state)
            let encodedMoves: Data = try JSONEncoder().encode(a)
            #expect(try JSONDecoder().decode([Move].self, from: encodedMoves) == a)
            let winning = Position(plan: fixture.winning, actionsSpent: fixture.winningActions)
            let encodedWinning: Data = try JSONEncoder().encode(winning)
            #expect(try JSONDecoder().decode(Position.self, from: encodedWinning) == winning)
        }
    }

    @Test(arguments: [0, 1, 2, 3])
    func agreesWithThePlayOnSeededWalks(quarter: Int) throws {
        var random = SeededRandom(seed: 2_531 + UInt64(quarter))
        var compared: Int = 0
        var acceptedCount: Int = 0
        for walk in 0..<50 {
            let fixture: CrystalQuarryFixture = Self.fixtures[(walk + quarter * 50) % Self.fixtures.count]
            let level: Level = fixture.level
            let rules = Puzzle(level: level)
            var play: Play = try Self.playing(level)
            var state: Position = rules.initialState
            for _ in 0..<(level.budget + 3) {
                let legal: [Move] = rules.moves(in: state)
                let move: Move
                if !legal.isEmpty && random.int(0...2) > 0 {
                    move = legal[random.int(0...(legal.count - 1))]
                } else {
                    move = Self.randomMove(&random, level: level)
                }
                let next: Position? = rules.apply(move, to: state)
                let trial: Play? = Self.played(move, on: play)
                #expect((trial != nil) == (next != nil), "\(move)")
                #expect(legal.contains(Self.named(move, level: level, plan: state.plan)) == (next != nil), "\(move)")
                if let next, let trial {
                    #expect(next.plan == trial.plan && next.actionsSpent == trial.actionsSpent)
                    #expect(rules.isSolved(next) == trial.report.wins)
                    state = next
                    play = trial
                    acceptedCount += 1
                }
                compared += 1
            }
            #expect(state.plan == play.plan && state.actionsSpent == play.actionsSpent)
            if play.actionsLeft == 0 { #expect(rules.moves(in: state).isEmpty) }
            // The goal test equals the play's commit outcome.
            var committed: Play = play
            try committed.apply(.commit, expecting: committed.fingerprint)
            #expect((committed.stage == .won) == rules.isSolved(state))
        }
        #expect(compared > 200 && acceptedCount > 100)
    }
}
