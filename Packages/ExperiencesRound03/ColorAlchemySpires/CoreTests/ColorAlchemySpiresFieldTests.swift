// ColorAlchemySpiresFieldTests — feature R03-G05-01 T-R03G0501-009 (FR-R03G0501-004 … 007, 010, 011;
// SC-R03G0501-004, 007; clarifications 1 … 5; counterexamples 1 … 3). Every beam's trace against an independent
// evaluation, eleven fixed judgements each equal to the independent evaluation and to hand-worked facts, the tray left,
// the puzzle moves and their refusals, and the pinned trace hash and judgement digest with the digest's limit.
//
// Independence: the evaluation never calls the field, `CellGrid` or `HueStep.adding`. A beam's line is computed from
// rows and columns (row r: r · columns + c for c = 0 … columns − 1; column c: r · columns + c for r = 0 … rows − 1),
// its hue after each cell is (h + δ) % 12 on plain integers (δ the transfer of the disc at the beam's height on a cell
// that is not a rock), and conflicts are found by brute force over every cell pair a < b at Manhattan distance 1,
// heights ascending. The reachable boards are re-enumerated by a separate breadth-first walk with its own move list
// and tray count.
//
// Fixtures (ColorAlchemySpiresLevelTests; worked out before the run with an independent model of the rules):
// - cas-judge (3 × 3, 2 heights, tray δ 1, 2, 4, 11; beam 0 row 0 at height 0, 0 → 5; beam 1 column 0 at height 1,
//   2 → 6): win {0: [0, 2], 2: [2]} (arrivals 5, 6); short {0: [2, 2]} (4, 6: beam 0 one step short); swap
//   {0: [2, 0], 2: [2]} (8, 3: the column beam takes δ 1 instead of δ 4); conflict {0: [0, 2], 1: [1, 2], 2: [1]}
//   (5, 6; conflicts (0, 1) at height 1 with δ 4 and (1, 2) at height 0, the first reported); diagonal win plus
//   {4: [3], 8: [3]}; heights win plus {6: [2], 7: [0, 2]} (δ 4 at heights 0 and 1 on neighbours 6, 7); wrap
//   {0: [3, 2], 1: [2], 2: [1]} (row trace 11, 3, 5 through δ 11).
// - cas-judge-fixed (a fixed [1] on cell 1): {0: [2, 2], 1: [1], 2: [3]} solves (row trace 4, 6, 5).
// - cas-mix (counterexample 1): the empty board arrives 0 and 4 (a blend would show 2, both targets) and is
//   wrongHue(0); {0: [0, 1]} solves.
// - cas-diagonal (counterexample 3): δ 5 on cells 4 and 8 (corner neighbours) solves.
// Digest: cas-mix reaches 259 boards; cas-bound-2 reaches 3,853 (defined); cas-bound-3 16,357 (nil).
//
// Pinning rule (tasks.md T-R03G0501-009): a pinned value "RECORD" prints the computed hash and records an issue; the
// lead pins the value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
@testable import ColorAlchemySpiresCore

@Suite struct ColorAlchemySpiresFieldTests {
    typealias Level = ColorAlchemySpiresLevel
    typealias Field = ColorAlchemySpiresField
    typealias Fixtures = ColorAlchemySpiresLevelTests

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned trace hash of the cas-judge win board. "RECORD" until the lead pins the value printed by two
    /// agreeing host runs; the test records an issue while it is "RECORD".
    static let pinnedWinTrace: String =
        "830a88d2ebad379f03fd0a819dd07f79da86b0b3a9b0e09c6930159c366ba0d7"
    /// The pinned judgement digest of cas-mix (259 boards). "RECORD" until the lead pins the value printed by two
    /// agreeing host runs; the test records an issue while it is "RECORD".
    static let pinnedMixDigest: String =
        "3f772521568cb907f65854ae4d0205497adcce9ea2b20c81e5c1f2856fdfe696"

    // MARK: Independent evaluation

    /// A judgement recomputed independently: arrivals and matches per beam, conflicts as [first, second, height],
    /// the reason as "-", "hue.<beam>" or "conflict.<first>-<second>.<height>".
    struct Brute: Equatable {
        let arrivals: [Int]
        let matches: [Bool]
        let conflicts: [[Int]]
        let reason: String
    }

    /// The cells of a beam's line in travel order, from rows and columns alone.
    static func line(_ level: Level, _ beam: SpireBeam) -> [Int] {
        var cells: [Int] = []
        if beam.axis == .row {
            for c in 0..<level.columns { cells.append(beam.index * level.columns + c) }
        } else {
            for r in 0..<level.rows { cells.append(r * level.columns + beam.index) }
        }
        return cells
    }

    /// The disc kind at `height` on `cell`, or nil for a rock or a lower stack.
    static func bruteDisc(_ level: Level, _ stacks: SpireStacks, _ cell: Int, _ height: Int) -> Int? {
        if level.cells[cell].kind == .rock { return nil }
        let stack: [Int] = stacks.cells[cell]
        return height < stack.count ? stack[height] : nil
    }

    /// The hue after each cell of the beam's line: (h + δ) % 12 on plain integers.
    static func bruteTrace(_ level: Level, _ stacks: SpireStacks, _ beam: SpireBeam) -> [Int] {
        var h: Int = beam.source.rawValue
        var result: [Int] = []
        for cell in line(level, beam) {
            if let kind = bruteDisc(level, stacks, cell, beam.height) { h = (h + level.tray[kind].transfer) % 12 }
            result.append(h)
        }
        return result
    }

    /// Every conflict by brute force: cell pairs a < b at Manhattan distance 1, heights ascending.
    static func bruteConflicts(_ level: Level, _ stacks: SpireStacks) -> [[Int]] {
        var result: [[Int]] = []
        let count: Int = level.rows * level.columns
        for a in 0..<count {
            for b in (a + 1)..<max(a + 1, count) {
                let dr: Int = abs(a / level.columns - b / level.columns)
                let dc: Int = abs(a % level.columns - b % level.columns)
                guard dr + dc == 1 else { continue }
                for height in 0..<level.heights {
                    guard let x = bruteDisc(level, stacks, a, height), let y = bruteDisc(level, stacks, b, height),
                          x == y else { continue }
                    result.append([a, b, height])
                }
            }
        }
        return result
    }

    /// The independent judgement of `stacks`.
    static func brute(_ level: Level, _ stacks: SpireStacks) -> Brute {
        var arrivals: [Int] = []
        var matches: [Bool] = []
        var reason: String = "-"
        for index in 0..<level.beams.count {
            let beam: SpireBeam = level.beams[index]
            let arrival: Int = bruteTrace(level, stacks, beam).last ?? beam.source.rawValue
            arrivals.append(arrival)
            matches.append(arrival == beam.target.rawValue)
            if arrival != beam.target.rawValue, reason == "-" { reason = "hue.\(index)" }
        }
        let conflicts: [[Int]] = bruteConflicts(level, stacks)
        if reason == "-", let first = conflicts.first { reason = "conflict.\(first[0])-\(first[1]).\(first[2])" }
        return Brute(arrivals: arrivals, matches: matches, conflicts: conflicts, reason: reason)
    }

    /// The field's judgement in the independent form.
    static func view(_ judgement: SpireJudgement) -> Brute {
        var arrivals: [Int] = []
        for arrival in judgement.arrivals { arrivals.append(arrival.rawValue) }
        var conflicts: [[Int]] = []
        for conflict in judgement.conflicts {
            conflicts.append([conflict.pair.first, conflict.pair.second, conflict.height])
        }
        var reason: String = "-"
        if let block = judgement.reason {
            switch block {
            case let .wrongHue(beam): reason = "hue.\(beam)"
            case let .conflict(conflict):
                reason = "conflict.\(conflict.pair.first)-\(conflict.pair.second).\(conflict.height)"
            }
        }
        return Brute(arrivals: arrivals, matches: judgement.matches, conflicts: conflicts, reason: reason)
    }

    /// The tray left recomputed: count minus the discs of each kind on plinths.
    static func bruteTrayLeft(_ level: Level, _ stacks: SpireStacks) -> [Int] {
        var left: [Int] = []
        for kind in 0..<level.tray.count {
            var used: Int = 0
            for cell in 0..<level.cells.count where level.cells[cell].kind == .plinth {
                for disc in stacks.cells[cell] where disc == kind { used += 1 }
            }
            left.append(level.tray[kind].count - used)
        }
        return left
    }

    // MARK: Fixed boards

    /// One fixed board: a label, its level, its stacks and the hand-worked arrivals and reason.
    struct Board {
        let label: String
        let level: Level
        let stacks: SpireStacks
        let arrivals: [Int]
        let reason: String
    }

    /// The eleven fixed boards of the file header.
    static func boards() throws -> [Board] {
        let judge: Level = try Fixtures.judgeLevel()
        let fixedLevel: Level = try Fixtures.judgeFixedLevel()
        let mix: Level = try Fixtures.mixLevel()
        let diagonal: Level = try Fixtures.diagonalLevel()
        let win: [(Int, [Int])] = [(0, [0, 2]), (2, [2])]
        var result: [Board] = []
        result.append(Board(label: "win", level: judge, stacks: Fixtures.stacks(9, win), arrivals: [5, 6],
                            reason: "-"))
        result.append(Board(label: "one step short", level: judge, stacks: Fixtures.stacks(9, [(0, [2, 2])]),
                            arrivals: [4, 6], reason: "hue.0"))
        result.append(Board(label: "stacking-order swap", level: judge,
                            stacks: Fixtures.stacks(9, [(0, [2, 0]), (2, [2])]), arrivals: [8, 3], reason: "hue.0"))
        result.append(Board(label: "same-height conflict", level: judge,
                            stacks: Fixtures.stacks(9, [(0, [0, 2]), (1, [1, 2]), (2, [1])]), arrivals: [5, 6],
                            reason: "conflict.0-1.1"))
        result.append(Board(label: "diagonal non-conflict", level: judge,
                            stacks: Fixtures.stacks(9, win + [(4, [3]), (8, [3])]), arrivals: [5, 6], reason: "-"))
        result.append(Board(label: "different-height non-conflict", level: judge,
                            stacks: Fixtures.stacks(9, win + [(6, [2]), (7, [0, 2])]), arrivals: [5, 6],
                            reason: "-"))
        result.append(Board(label: "δ 11 wrap", level: judge,
                            stacks: Fixtures.stacks(9, [(0, [3, 2]), (1, [2]), (2, [1])]), arrivals: [5, 6],
                            reason: "-"))
        result.append(Board(label: "fixed spire's contribution", level: fixedLevel,
                            stacks: Fixtures.stacks(9, [(0, [2, 2]), (1, [1]), (2, [3])]), arrivals: [5, 6],
                            reason: "-"))
        result.append(Board(label: "no additive mixing", level: mix, stacks: Fixtures.stacks(4), arrivals: [0, 4],
                            reason: "hue.0"))
        result.append(Board(label: "mix solved", level: mix, stacks: Fixtures.stacks(4, [(0, [0, 1])]),
                            arrivals: [2, 2], reason: "-"))
        result.append(Board(label: "corner neighbours", level: diagonal,
                            stacks: Fixtures.stacks(9, [(4, [0]), (8, [0])]), arrivals: [5, 5], reason: "-"))
        return result
    }

    @Test func fixedJudgementsEqualTheIndependentEvaluation() throws {
        let list: [Board] = try Self.boards()
        #expect(list.count >= 8)
        for board in list {
            let judgement: SpireJudgement = Field.judge(board.level, stacks: board.stacks)
            let expected: Brute = Self.brute(board.level, board.stacks)
            #expect(Self.view(judgement) == expected, "\(board.label) equals the independent evaluation")
            #expect(expected.arrivals == board.arrivals, "\(board.label) hand-worked arrivals")
            #expect(expected.reason == board.reason, "\(board.label) hand-worked reason")
            #expect(judgement.isSolved == (board.reason == "-"), "\(board.label) solved flag")
            #expect(judgement.arrivals.count == board.level.beams.count)
        }
    }

    @Test func reasonsAndCounterexamples() throws {
        let list: [Board] = try Self.boards()
        let conflict: SpireJudgement = Field.judge(list[3].level, stacks: list[3].stacks)
        #expect(conflict.matches == [true, true], "every beam reaches its target")
        let first: SpireConflict = SpireConflict(pair: CellPair(first: 0, second: 1), height: 1)
        let second: SpireConflict = SpireConflict(pair: CellPair(first: 1, second: 2), height: 0)
        #expect(conflict.conflicts == [first, second], "pair order outer, heights inner")
        #expect(conflict.reason == .conflict(first), "the first pair, never solved")
        let short: SpireJudgement = Field.judge(list[1].level, stacks: list[1].stacks)
        #expect(short.reason == .wrongHue(beam: 0))
        #expect(short.matches == [false, true])
        let swap: SpireJudgement = Field.judge(list[2].level, stacks: list[2].stacks)
        #expect(swap.matches == [false, false], "a swapped stack turns both beams wrongly (counterexample 2)")
        let mix: Board = list[8]
        let blended: Int = (mix.arrivals[0] + mix.arrivals[1]) / 2
        #expect(blended == mix.level.beams[0].target.rawValue && blended == mix.level.beams[1].target.rawValue,
                "a blend would show both targets")
        #expect(Field.judge(mix.level, stacks: mix.stacks).reason == .wrongHue(beam: 0), "beams never mix")
        let corner: Board = list[10]
        #expect(abs(4 / 3 - 8 / 3) == 1 && abs(4 % 3 - 8 % 3) == 1, "cells 4 and 8 touch only at a corner")
        #expect(Field.conflicts(corner.level, stacks: corner.stacks).isEmpty, "orthogonal neighbours only")
        let heights: Board = list[5]
        #expect(Field.conflicts(heights.level, stacks: heights.stacks).isEmpty, "different heights never conflict")
        let wrongFirst: SpireStacks = Fixtures.stacks(9, [(0, [0, 2]), (1, [1, 2]), (2, [0])])
        #expect(Field.judge(list[3].level, stacks: wrongFirst).reason == .wrongHue(beam: 0),
                "a wrong beam is reported before a conflict")
    }

    // MARK: Trace

    /// Several stackings of cas-09-maximal: plinth c holds c % 4 discs of kinds (c + i) % 6 (capped at 3).
    static func maximalStackings(_ level: Level) -> [SpireStacks] {
        var result: [SpireStacks] = [level.startStacks]
        for shift in 0..<3 {
            var cells: [[Int]] = level.startStacks.cells
            for cell in 0..<cells.count where level.cells[cell].kind == .plinth {
                var stack: [Int] = []
                for i in 0..<min(3, (cell + shift) % 4) { stack.append((cell + i + shift) % 6) }
                cells[cell] = stack
            }
            result.append(SpireStacks(cells: cells))
        }
        return result
    }

    @Test func everyTraceEqualsTheIndependentEvaluation() throws {
        var cases: [(Level, SpireStacks)] = []
        for board in try Self.boards() { cases.append((board.level, board.stacks)) }
        let maximal: Level = try Fixtures.maximal()
        for stacks in Self.maximalStackings(maximal) { cases.append((maximal, stacks)) }
        for level in try Fixtures.fixtures() { cases.append((level, level.startStacks)) }
        var traced: Int = 0
        for (level, stacks) in cases {
            for index in 0..<level.beams.count {
                let field: [HueStep] = Field.trace(level, stacks: stacks, beam: index)
                var values: [Int] = []
                for hue in field { values.append(hue.rawValue) }
                #expect(values == Self.bruteTrace(level, stacks, level.beams[index]), "\(level.id) beam \(index)")
                traced += 1
            }
            #expect(Field.trace(level, stacks: stacks, beam: level.beams.count).isEmpty, "no such beam")
            #expect(Field.trace(level, stacks: stacks, beam: -1).isEmpty)
        }
        #expect(traced >= 40)
        let list: [Board] = try Self.boards()
        var wrap: [Int] = []
        for hue in Field.trace(list[6].level, stacks: list[6].stacks, beam: 0) { wrap.append(hue.rawValue) }
        #expect(wrap == [11, 3, 5], "δ 11 wraps 0 to 11, then 4 and 2 more")
        var fixedRow: [Int] = []
        for hue in Field.trace(list[7].level, stacks: list[7].stacks, beam: 0) { fixedRow.append(hue.rawValue) }
        #expect(fixedRow == [4, 6, 5], "the fixed spire adds 2 on cell 1")
        var column: [Int] = []
        for hue in Field.trace(list[0].level, stacks: list[0].stacks, beam: 1) { column.append(hue.rawValue) }
        #expect(column == [6, 6, 6], "the column beam takes only height 1 of cell 0")
        let rocky: Level = try Fixtures.rockLevel()
        let onRock: SpireStacks = Fixtures.stacks(9, [(3, [0]), (4, [0]), (5, [0])])
        var rockRow: [Int] = []
        for hue in Field.trace(rocky, stacks: onRock, beam: 0) { rockRow.append(hue.rawValue) }
        #expect(rockRow == [5, 5, 9], "a rock never turns a beam, even with a stray disc")
    }

    // MARK: Tray, moves and apply

    @Test func trayLeftCountsPlinthsOnly() throws {
        let list: [Board] = try Self.boards()
        #expect(Field.trayLeft(list[0].level, stacks: list[0].stacks) == [3, 4, 2, 2])
        #expect(Field.trayLeft(list[7].level, stacks: list[7].stacks) == [4, 4, 2, 1], "the fixed disc is free")
        #expect(Field.trayLeft(list[4].level, stacks: list[4].stacks) == [3, 4, 2, 0])
        let start: Level = try Fixtures.start()
        #expect(Field.trayLeft(start, stacks: start.startStacks) == [1, 2, 1], "counts include starting stacks")
        let mixed: Level = try Fixtures.mixed()
        #expect(Field.trayLeft(mixed, stacks: mixed.startStacks) == [2, 3, 2, 2], "fixed spires never draw")
        for board in list {
            #expect(Field.trayLeft(board.level, stacks: board.stacks) == Self.bruteTrayLeft(board.level, board.stacks),
                    "\(board.label)")
        }
    }

    @Test func movesAreListedInTheFixedOrder() throws {
        let mix: Level = try Fixtures.mixLevel()
        var expected: [SpireMove] = []
        for cell in 0..<4 {
            expected.append(.place(cell: cell, kind: 0))
            expected.append(.place(cell: cell, kind: 1))
            expected.append(.lift(cell: cell))
        }
        #expect(Field.moves(mix) == expected)
        let fixedLevel: Level = try Fixtures.fixedLevel()
        let moves: [SpireMove] = Field.moves(fixedLevel)
        #expect(moves.count == 8 * 3, "the fixed spire has no move")
        #expect(moves.first == .place(cell: 1, kind: 0))
        let rocky: Level = try Fixtures.rockLevel()
        #expect(!Field.moves(rocky).contains(.lift(cell: 4)), "the rock has no move")
    }

    @Test func applyPlacesLiftsAndRefuses() throws {
        let mix: Level = try Fixtures.mixLevel()
        let empty: SpireStacks = mix.startStacks
        let one: SpireStacks? = Field.apply(.place(cell: 0, kind: 0), to: empty, in: mix)
        #expect(one == Fixtures.stacks(4, [(0, [0])]))
        guard let first = one, let two = Field.apply(.place(cell: 0, kind: 0), to: first, in: mix) else {
            Issue.record("two places of kind 0 are accepted")
            return
        }
        #expect(two == Fixtures.stacks(4, [(0, [0, 0])]))
        #expect(Field.apply(.place(cell: 0, kind: 1), to: two, in: mix) == nil, "a full stack")
        #expect(Field.apply(.place(cell: 1, kind: 0), to: two, in: mix) == nil, "no disc of kind 0 left")
        #expect(Field.apply(.place(cell: 1, kind: 1), to: two, in: mix) == Fixtures.stacks(4, [(0, [0, 0]), (1, [1])]))
        #expect(Field.apply(.lift(cell: 1), to: two, in: mix) == nil, "a lift from an empty stack")
        #expect(Field.apply(.lift(cell: 0), to: two, in: mix) == first, "a lift returns the top disc")
        #expect(Field.apply(.place(cell: 0, kind: 2), to: empty, in: mix) == nil, "an unknown kind")
        #expect(Field.apply(.place(cell: 0, kind: -1), to: empty, in: mix) == nil)
        #expect(Field.apply(.place(cell: 4, kind: 0), to: empty, in: mix) == nil, "outside the board")
        #expect(Field.apply(.lift(cell: -1), to: empty, in: mix) == nil)
        #expect(Field.apply(.place(cell: 0, kind: 0), to: Fixtures.stacks(3), in: mix) == nil, "another size")
        let fixedLevel: Level = try Fixtures.fixedLevel()
        #expect(Field.apply(.place(cell: 0, kind: 0), to: fixedLevel.startStacks, in: fixedLevel) == nil,
                "a fixed spire")
        #expect(Field.apply(.lift(cell: 0), to: fixedLevel.startStacks, in: fixedLevel) == nil)
        let rocky: Level = try Fixtures.rockLevel()
        #expect(Field.apply(.place(cell: 4, kind: 0), to: rocky.startStacks, in: rocky) == nil, "a rock")
        let start: Level = try Fixtures.start()
        let lifted: SpireStacks? = Field.apply(.lift(cell: 5), to: start.startStacks, in: start)
        #expect(lifted?.cells[5] == [1], "a starting disc lifts like any other")
        if let lifted {
            #expect(Field.trayLeft(start, stacks: lifted) == [2, 2, 1], "and returns to the tray")
        }
    }

    // MARK: Trace hash

    @Test func traceHashIsPinnedAndHashesEveryHue() throws {
        let list: [Board] = try Self.boards()
        let win: Board = list[0]
        var bytes: [UInt8] = []
        for beam in win.level.beams {
            for value in Self.bruteTrace(win.level, win.stacks, beam) { bytes.append(UInt8(value)) }
        }
        #expect(bytes == [1, 1, 5, 6, 6, 6])
        let hash: String = Field.traceHash(win.level, stacks: win.stacks)
        #expect(hash == StableHash.sha256Hex(bytes), "one byte per hue, beams in order")
        #expect(hash.count == 64)
        #expect(Field.traceHash(list[2].level, stacks: list[2].stacks) != hash, "a swapped stack changes the hash")
        if Self.pinnedWinTrace == "RECORD" {
            print("ColorAlchemySpiresFieldTests pin trace cas-judge win: \(hash)")
            Issue.record("trace hash of the cas-judge win board not pinned yet: \(hash)")
        } else {
            #expect(hash == Self.pinnedWinTrace, "pinned trace hash")
        }
    }

    // MARK: Judgement digest

    /// The stacks reachable from the start by an independent breadth-first walk (plinths row-major, each kind then a
    /// lift), or nil when more than `limit` are reached.
    static func bruteBoards(_ level: Level, limit: Int) -> [[[Int]]]? {
        let start: [[Int]] = level.startStacks.cells
        var seen: Set<[[Int]]> = [start]
        var order: [[[Int]]] = [start]
        var head: Int = 0
        while head < order.count {
            let board: [[Int]] = order[head]
            head += 1
            for cell in 0..<board.count where level.cells[cell].kind == .plinth {
                var nexts: [[[Int]]] = []
                for kind in 0..<level.tray.count where board[cell].count < level.heights {
                    let left: Int = bruteTrayLeft(level, SpireStacks(cells: board))[kind]
                    if left > 0 {
                        var next: [[Int]] = board
                        next[cell].append(kind)
                        nexts.append(next)
                    }
                }
                if !board[cell].isEmpty {
                    var next: [[Int]] = board
                    next[cell].removeLast()
                    nexts.append(next)
                }
                for next in nexts where !seen.contains(next) {
                    seen.insert(next)
                    if seen.count > limit { return nil }
                    order.append(next)
                }
            }
        }
        return order
    }

    /// The digest text of every reachable board, built from the independent walk and evaluation.
    static func bruteDigestText(_ level: Level) -> String {
        var text: String = ""
        for board in bruteBoards(level, limit: 4_096) ?? [] {
            let stacks: SpireStacks = SpireStacks(cells: board)
            let judged: Brute = brute(level, stacks)
            var cellTexts: [String] = []
            for stack in board {
                var parts: [String] = []
                for kind in stack { parts.append(String(kind)) }
                cellTexts.append(parts.joined(separator: ","))
            }
            var hues: [String] = []
            for arrival in judged.arrivals { hues.append(String(arrival)) }
            var conflicts: [String] = []
            for conflict in judged.conflicts { conflicts.append("\(conflict[0])-\(conflict[1]).\(conflict[2])") }
            text += cellTexts.joined(separator: ";") + "|" + hues.joined(separator: ",") + "|"
                + conflicts.joined(separator: ";") + "|" + judged.reason + "\n"
        }
        return text
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableBoard() throws {
        let mix: Level = try Fixtures.mixLevel()
        let boards: [[[Int]]]? = Self.bruteBoards(mix, limit: 4_096)
        #expect(boards?.count == 259, "259 reachable boards")
        let text: String = Self.bruteDigestText(mix)
        var lines: Int = 0
        for byte in text.utf8 where byte == 0x0A { lines += 1 }
        #expect(lines == 259, "one line per board")
        let digest: String? = Field.judgementDigest(mix)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        #expect(Field.judgementDigest(mix) == digest, "repeatable")
        let value: String = digest ?? "nil"
        if Self.pinnedMixDigest == "RECORD" {
            print("ColorAlchemySpiresFieldTests pin digest cas-mix: \(value)")
            Issue.record("judgement digest of cas-mix not pinned yet: \(value)")
        } else {
            #expect(value == Self.pinnedMixDigest, "pinned judgement digest")
        }
    }

    @Test func judgementDigestIsBoundedAt4096Boards() throws {
        #expect(Field.digestLimit == 4_096)
        let under: Level = try Fixtures.boundLevel(count: 2)
        #expect(Self.bruteBoards(under, limit: 4_096)?.count == 3_853, "3,853 boards are reachable")
        let digest: String? = Field.judgementDigest(under)
        #expect(digest == StableHash.sha256Hex(Array(Self.bruteDigestText(under).utf8)), "defined under the limit")
        let over: Level = try Fixtures.boundLevel(count: 3)
        #expect(Self.bruteBoards(over, limit: 4_096) == nil, "more than 4,096 boards are reachable")
        #expect(Field.judgementDigest(over) == nil, "no digest above the limit")
        let judge: Level = try Fixtures.judgeLevel()
        #expect(Field.judgementDigest(judge) == nil)
        let maximal: Level = try Fixtures.maximal()
        #expect(Field.judgementDigest(maximal) == nil, "the maximal level stops early")
    }
}
