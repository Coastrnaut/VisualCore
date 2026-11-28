// ErosionPainterPuzzleTests — feature 521 (R02-G23-01) T-R02G2301-005 (FR-R02G2301-011; research R14). The R02-F23
// puzzle contract of Erosion Painter: the rules id and the start position; the fixture's winning arrangement is solved
// and the start is not; the legal moves in the order of research R14 (raises on editable cells in ascending
// (row, column), lowers likewise, spillways likewise, rains on board cells ascending, clearRains of placed clouds
// ascending), compared with an independent enumeration written from data-model.md's action rules; none with the budget
// spent; the run and refused moves give nil; and agreement with the play on 200 seeded walks (a move is legal in the
// puzzle exactly when the play accepts it in `playing` with actions left, both produce the same arrangement and actions
// spent, refused moves are never listed, and the goal test equals the play's run outcome). Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreSimulation
@testable import ErosionPainterCore

@Suite struct ErosionPainterPuzzleTests {
    typealias Puzzle = ErosionPainterPuzzle
    typealias Position = ErosionPainterPuzzle.Position
    typealias Action = ErosionPainterAction
    typealias Level = ErosionPainterLevel
    typealias Cell = ErosionPainterCell
    typealias Arrangement = ErosionPainterArrangement
    typealias Play = ErosionPainterPlay

    /// The fixtures of the feature seed used here.
    static let fixtures: [ErosionPainterFixture] = ErosionPainterFixture.all(count: 40)

    /// The height of `cell` with the edits of `arrangement` applied, computed by hand.
    static func height(_ cell: Cell, level: Level, arrangement: Arrangement) -> Int {
        var value: Int = level.heights[cell.row][cell.column]
        for edit in arrangement.edits where edit.cell == cell { value += edit.delta }
        return value
    }

    /// The reserve left with `arrangement`, computed by hand: the level's reserve less every edit's delta.
    static func reserveLeft(level: Level, arrangement: Arrangement) -> Int {
        var value: Int = level.reserve
        for edit in arrangement.edits { value -= edit.delta }
        return value
    }

    /// The board cells in ascending (row, column).
    static func boardCells(_ level: Level) -> [Cell] {
        var cells: [Cell] = []
        for row in 0..<level.height {
            for column in 0..<level.width { cells.append(Cell(column: column, row: row)) }
        }
        return cells
    }

    /// The editable cells in ascending (row, column), sorted by hand.
    static func editableCells(_ level: Level) -> [Cell] {
        var cells: [Cell] = level.editable
        cells.sort { (p: Cell, q: Cell) -> Bool in p.row != q.row ? p.row < q.row : p.column < q.column }
        return cells
    }

    /// An independent enumeration of the legal moves, checked here by hand from data-model.md's action rules.
    static func handMoves(_ state: Position, level: Level) -> [Action] {
        guard state.actionsSpent >= 0 && state.actionsSpent < level.budget else { return [] }
        let a: Arrangement = state.arrangement
        let editable: [Cell] = editableCells(level)
        let reserve: Int = reserveLeft(level: level, arrangement: a)
        var moves: [Action] = []
        for cell in editable where height(cell, level: level, arrangement: a) < level.ceiling && reserve >= 1 {
            moves.append(.raise(cell))
        }
        for cell in editable where height(cell, level: level, arrangement: a) - 1 >= level.floor {
            moves.append(.lower(cell))
        }
        for cell in editable where height(cell, level: level, arrangement: a) - 2 >= level.floor {
            moves.append(.spillway(cell))
        }
        if a.clouds.count < level.maxClouds {
            for cell in boardCells(level) {
                if level.outlets.contains(cell) || level.fixedRain.contains(cell) || a.clouds.contains(cell) {
                    continue
                }
                moves.append(.rain(cell))
            }
        }
        var placed: [Cell] = a.clouds
        placed.sort { (p: Cell, q: Cell) -> Bool in p.row != q.row ? p.row < q.row : p.column < q.column }
        for cell in placed { moves.append(.clearRain(cell)) }
        return moves
    }

    /// The R14 rank of a move: (group, key), group 0 raise, 1 lower, 2 spillway, 3 rain, 4 clearRain, 5 run.
    static func rank(_ move: Action, width: Int) -> (Int, Int) {
        switch move {
        case .raise(let c): return (0, c.row * width + c.column)
        case .lower(let c): return (1, c.row * width + c.column)
        case .spillway(let c): return (2, c.row * width + c.column)
        case .rain(let c): return (3, c.row * width + c.column)
        case .clearRain(let c): return (4, c.row * width + c.column)
        case .run: return (5, 0)
        }
    }

    /// Whether `moves` follow the order of research R14 strictly.
    static func inOrder(_ moves: [Action], width: Int) -> Bool {
        var index: Int = 1
        while index < moves.count {
            let p: (Int, Int) = rank(moves[index - 1], width: width)
            let q: (Int, Int) = rank(moves[index], width: width)
            if !(p.0 < q.0 || (p.0 == q.0 && p.1 < q.1)) { return false }
            index += 1
        }
        return true
    }

    /// A random action, legal or not, including cells just off the board, editable cells and the run.
    static func randomAction(_ random: inout SeededRandom, level: Level, arrangement: Arrangement) -> Action {
        var cell = Cell(column: random.int(-1...level.width), row: random.int(-1...level.height))
        if !level.editable.isEmpty && random.int(0...1) == 0 {
            cell = level.editable[random.int(0...(level.editable.count - 1))]
        }
        switch random.int(0...5) {
        case 0: return .raise(cell)
        case 1: return .lower(cell)
        case 2: return .spillway(cell)
        case 3: return .rain(cell)
        case 4:
            if !arrangement.clouds.isEmpty && random.int(0...1) == 0 {
                return .clearRain(arrangement.clouds[random.int(0...(arrangement.clouds.count - 1))])
            }
            return .clearRain(cell)
        default: return .run
        }
    }

    /// A play of `level` in stage `playing`.
    static func playing(_ level: Level) throws -> Play {
        var play = Play(level: level)
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        return play
    }

    @Test func rulesIDStartAndGoal() throws {
        let fixture: ErosionPainterFixture = Self.fixtures[0]
        let puzzle = Puzzle(level: fixture.level)
        #expect(puzzle.rulesID == "r02-g23-erosion-painter")
        #expect(puzzle.initialState == Position(arrangement: fixture.level.start, actionsSpent: 0))
        #expect(puzzle.initialState.arrangement.edits.isEmpty && puzzle.initialState.arrangement.clouds.isEmpty)
        let data: Data = try JSONEncoder().encode(puzzle.initialState)
        #expect(try JSONDecoder().decode(Position.self, from: data) == puzzle.initialState)
        for fixture in Self.fixtures {
            let rules = Puzzle(level: fixture.level)
            #expect(!rules.isSolved(rules.initialState))
            #expect(rules.isSolved(Position(arrangement: fixture.winning, actionsSpent: 0)))
        }
    }

    @Test func moveOrderAndRefusals() throws {
        for fixture in Self.fixtures {
            let level: Level = fixture.level
            let rules = Puzzle(level: level)
            var state: Position = rules.initialState
            // The known actions are legal moves in R14 order and reach a solved position.
            for action in fixture.actions.dropLast() {
                let legal: [Action] = rules.moves(in: state)
                #expect(legal == Self.handMoves(state, level: level))
                #expect(Self.inOrder(legal, width: level.width))
                #expect(legal.count <= 4 * level.width * level.height + 6)
                #expect(legal.contains(action))
                guard let next = rules.apply(action, to: state) else {
                    Issue.record("known action refused")
                    break
                }
                #expect(next.actionsSpent == state.actionsSpent + 1)
                state = next
            }
            #expect(rules.isSolved(state) && state.arrangement == fixture.winning)
            // With the winning edits and clouds present, the list still matches and keeps its order.
            let legal: [Action] = rules.moves(in: state)
            #expect(legal == Self.handMoves(state, level: level) && Self.inOrder(legal, width: level.width))
            // The run and a spent budget are refused.
            #expect(rules.apply(.run, to: state) == nil && !legal.contains(.run))
            let spent = Position(arrangement: level.start, actionsSpent: level.budget)
            #expect(rules.moves(in: spent).isEmpty)
            if let cell = level.editable.first { #expect(rules.apply(.lower(cell), to: spent) == nil) }
            #expect(rules.moves(in: Position(arrangement: level.start, actionsSpent: -1)).isEmpty)
            // Locked cells, outlets, off-board cells and a clear without a cloud are refused.
            let outlet: Cell = level.outlets[0]
            #expect(rules.apply(.raise(outlet), to: rules.initialState) == nil)
            #expect(rules.apply(.rain(outlet), to: rules.initialState) == nil)
            #expect(rules.apply(.lower(Cell(column: -1, row: 0)), to: rules.initialState) == nil)
            #expect(rules.apply(.rain(Cell(column: level.width, row: 0)), to: rules.initialState) == nil)
            #expect(rules.apply(.clearRain(outlet), to: rules.initialState) == nil)
            for cell in level.fixedRain { #expect(rules.apply(.rain(cell), to: rules.initialState) == nil) }
        }
    }

    @Test func editsCancelAndStaySorted() throws {
        var checked: Int = 0
        for fixture in Self.fixtures {
            let level: Level = fixture.level
            let rules = Puzzle(level: level)
            let editable: [Cell] = Self.editableCells(level)
            guard editable.count >= 2 else { continue }
            let first: Cell = editable[0]
            let last: Cell = editable[editable.count - 1]
            // A lower then a raise of the same cell returns to the start arrangement (no zero edit kept).
            guard let lowered = rules.apply(.lower(last), to: rules.initialState) else { continue }
            #expect(lowered.arrangement.edits == [ErosionPainterEdit(cell: last, delta: -1)])
            if let back = rules.apply(.raise(last), to: lowered) {
                #expect(back.arrangement == level.start && back.actionsSpent == 2)
            }
            // Edits stay sorted by cell with one per cell.
            if let both = rules.apply(.lower(first), to: lowered) {
                #expect(both.arrangement.edits.map { $0.cell } == [first, last])
                if let deeper = rules.apply(.spillway(first), to: both) {
                    #expect(deeper.arrangement.edits[0] == ErosionPainterEdit(cell: first, delta: -3))
                }
            }
            checked += 1
        }
        #expect(checked > 0)
    }

    @Test(arguments: [0, 1, 2, 3])
    func agreesWithThePlayOnSeededWalks(quarter: Int) throws {
        var random = SeededRandom(seed: 2_521 + UInt64(quarter))
        var compared: Int = 0
        for walk in 0..<50 {
            let fixture: ErosionPainterFixture = Self.fixtures[(walk + quarter * 50) % Self.fixtures.count]
            let rules = Puzzle(level: fixture.level)
            var play: Play = try Self.playing(fixture.level)
            var state: Position = rules.initialState
            for _ in 0..<(fixture.level.budget + 6) {
                let legal: [Action] = rules.moves(in: state)
                let move: Action
                if !legal.isEmpty && random.int(0...2) > 0 {
                    move = legal[random.int(0...(legal.count - 1))]
                } else {
                    move = Self.randomAction(&random, level: fixture.level, arrangement: state.arrangement)
                }
                let next: Position? = rules.apply(move, to: state)
                var trial: Play = play
                let accepted: Bool = (try? trial.apply(move, expecting: trial.fingerprint)) != nil
                if case .run = move {
                    // The goal test equals the play's run outcome; the run is never a puzzle move.
                    #expect(next == nil && !legal.contains(move))
                    #expect(accepted && (trial.stage == .won) == rules.isSolved(state))
                    continue
                }
                #expect(accepted == (next != nil), "\(move)")
                #expect(legal.contains(move) == (next != nil))
                if let next, accepted {
                    #expect(next.arrangement == trial.arrangement && next.actionsSpent == trial.actionsSpent)
                    #expect(rules.isSolved(next) == trial.report.wins)
                    state = next
                    play = trial
                } else {
                    // A refused move changes nothing in the play.
                    #expect(trial == play)
                }
                compared += 1
            }
            if play.actionsLeft == 0 { #expect(rules.moves(in: state).isEmpty) }
        }
        #expect(compared > 300)
    }
}
