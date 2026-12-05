// ColorAlchemySpiresProbeTests — feature R03-G05-03 (planning probe of spec clarification 2; research D6). Draws a few
// rough candidate levels per band shape (random target, beams over its discs, tray at the target's use plus a spare
// of 0 or 1, a start a few edits away), solves them with the R03-G05-02 solver and prints the work, the certificate
// size and the solving count, so the band shapes can be narrowed before the compiler is built. It asserts only that
// every drawn level is decided or reported; the figures are read from the log.

import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorAlchemySpiresCore

@Suite struct ColorAlchemySpiresProbeTests {
    struct Shape {
        let name: String
        let rows: Int
        let columns: Int
        let heights: Int
        let kinds: Int
        let beams: ClosedRange<Int>
        let rocks: ClosedRange<Int>
        let fixed: ClosedRange<Int>
        let spare: ClosedRange<Int>
    }

    /// The band shapes of spec clarification 2 after the narrowing of research D6 (bands 4 and 5 with 2 kinds; band 5
    /// with 3 … 4 rocks and a tight tray). The rejected 3-kind shapes of heights 2 are recorded in research D6.
    static let shapes: [Shape] = [
        Shape(name: "b1", rows: 2, columns: 3, heights: 1, kinds: 2, beams: 1...2, rocks: 0...1, fixed: 0...0,
              spare: 1...1),
        Shape(name: "b2", rows: 3, columns: 3, heights: 1, kinds: 3, beams: 3...4, rocks: 1...2, fixed: 0...0,
              spare: 1...1),
        Shape(name: "b3", rows: 3, columns: 4, heights: 1, kinds: 3, beams: 4...5, rocks: 1...2, fixed: 1...2,
              spare: 0...1),
        Shape(name: "b4", rows: 3, columns: 4, heights: 2, kinds: 2, beams: 4...6, rocks: 1...2, fixed: 1...2,
              spare: 0...1),
        Shape(name: "b5", rows: 4, columns: 4, heights: 2, kinds: 2, beams: 5...8, rocks: 3...4, fixed: 1...2,
              spare: 0...0),
    ]

    /// One rough candidate, or nil when the draw does not give a valid level.
    static func draw(_ shape: Shape, _ random: inout SeededRandom) -> ColorAlchemySpiresLevel? {
        let count: Int = shape.rows * shape.columns
        var order: [Int] = Array(0..<count)
        for index in stride(from: count - 1, to: 0, by: -1) {
            order.swapAt(index, random.int(0...index))
        }
        let rocks: Int = random.int(shape.rocks)
        let fixedCount: Int = random.int(shape.fixed)
        var transfers: [Int] = []
        while transfers.count < shape.kinds {
            let value: Int = random.int(1...11)
            if !transfers.contains(value) { transfers.append(value) }
        }
        transfers.sort()
        var kinds: [SpireCellKind] = Array(repeating: .plinth, count: count)
        for index in 0..<rocks { kinds[order[index]] = .rock }
        for index in rocks..<(rocks + fixedCount) { kinds[order[index]] = .fixed }
        var stacks: [[Int]] = Array(repeating: [], count: count)
        func conflicts(_ cell: Int, _ stack: [Int]) -> Bool {
            let row: Int = cell / shape.columns
            let column: Int = cell % shape.columns
            var neighbours: [Int] = []
            if column > 0 { neighbours.append(cell - 1) }
            if column + 1 < shape.columns { neighbours.append(cell + 1) }
            if row > 0 { neighbours.append(cell - shape.columns) }
            if row + 1 < shape.rows { neighbours.append(cell + shape.columns) }
            for other in neighbours where kinds[other] != .rock {
                for height in 0..<min(stack.count, stacks[other].count) where stack[height] == stacks[other][height] {
                    return true
                }
            }
            return false
        }
        for cell in 0..<count where kinds[cell] != .rock {
            for _ in 0..<8 {
                let low: Int = kinds[cell] == .fixed ? 1 : 0
                let height: Int = random.int(low...shape.heights)
                var stack: [Int] = []
                for _ in 0..<height { stack.append(random.int(0...(shape.kinds - 1))) }
                if !conflicts(cell, stack) { stacks[cell] = stack; break }
            }
            if kinds[cell] == .fixed && stacks[cell].isEmpty { return nil }
        }
        // Lines with a target plinth disc at a height.
        struct Line: Hashable { let axis: BeamAxis; let index: Int; let height: Int }
        func cells(_ line: Line) -> [Int] {
            line.axis == .row ? (0..<shape.columns).map { line.index * shape.columns + $0 }
                : (0..<shape.rows).map { $0 * shape.columns + line.index }
        }
        var lines: [Line] = []
        for height in 0..<shape.heights {
            for row in 0..<shape.rows { lines.append(Line(axis: .row, index: row, height: height)) }
            for column in 0..<shape.columns { lines.append(Line(axis: .column, index: column, height: height)) }
        }
        lines = lines.filter { line in
            cells(line).contains { kinds[$0] == .plinth && stacks[$0].count > line.height }
        }
        for index in stride(from: lines.count - 1, to: 0, by: -1) { lines.swapAt(index, random.int(0...index)) }
        var chosen: [Line] = Array(lines.prefix(random.int(shape.beams)))
        for cell in 0..<count where kinds[cell] == .plinth {
            for height in 0..<stacks[cell].count {
                if !chosen.contains(where: { $0.height == height && cells($0).contains(cell) }) {
                    chosen.append(Line(axis: random.int(0...1) == 0 ? .row : .column,
                                       index: random.int(0...1) == 0 ? cell / shape.columns : cell % shape.columns,
                                       height: height))
                    let last: Line = chosen[chosen.count - 1]
                    if !cells(last).contains(cell) {
                        chosen[chosen.count - 1] = Line(axis: last.axis == .row ? .column : .row,
                                                        index: last.axis == .row ? cell % shape.columns
                                                            : cell / shape.columns, height: height)
                    }
                }
            }
        }
        chosen = Array(Set(chosen)).sorted { ($0.height, $0.axis.rawValue, $0.index) < ($1.height, $1.axis.rawValue,
                                                                                            $1.index) }
        if chosen.count > ColorAlchemySpiresLevel.beamRange.upperBound { return nil }
        var beams: [SpireBeam] = []
        for line in chosen {
            let source: Int = random.int(0...11)
            var hue: Int = source
            for cell in cells(line) where kinds[cell] != .rock && stacks[cell].count > line.height {
                hue = (hue + transfers[stacks[cell][line.height]]) % 12
            }
            beams.append(SpireBeam(axis: line.axis, index: line.index, height: line.height,
                                   source: HueStep(wrapping: source), target: HueStep(wrapping: hue)))
        }
        var use: [Int] = Array(repeating: 0, count: shape.kinds)
        for cell in 0..<count where kinds[cell] == .plinth { for kind in stacks[cell] { use[kind] += 1 } }
        var tray: [DiscKind] = []
        for kind in 0..<shape.kinds {
            tray.append(DiscKind(transfer: transfers[kind], count: max(1, min(9, use[kind] + random.int(shape.spare)))))
        }
        // Start: lift every plinth's top disc with probability 1/2.
        var start: [[Int]] = stacks
        for cell in 0..<count where kinds[cell] == .plinth && !start[cell].isEmpty && random.int(0...1) == 0 {
            start[cell].removeLast()
        }
        var cellsOut: [SpireCell] = []
        for cell in 0..<count {
            switch kinds[cell] {
            case .rock: cellsOut.append(SpireCell(kind: .rock, stack: []))
            case .fixed: cellsOut.append(SpireCell(kind: .fixed, stack: stacks[cell]))
            case .plinth: cellsOut.append(SpireCell(kind: .plinth, stack: start[cell]))
            }
        }
        do {
            return try ColorAlchemySpiresLevel(id: "probe", rows: shape.rows, columns: shape.columns,
                                               heights: shape.heights, cells: cellsOut, tray: tray, beams: beams,
                                               budget: 50)
        } catch {
            return nil
        }
    }

    @Test(arguments: 0..<shapes.count) func probe(_ shapeIndex: Int) throws {
        let shape: Shape = Self.shapes[shapeIndex]
        var random: SeededRandom = SeededRandom(seed: 0x5EED_0000 + UInt64(shapeIndex))
        var lines: [String] = []
        var drawn: Int = 0
        var attempts: Int = 0
        while drawn < 20 && attempts < 400 {
            attempts += 1
            guard let level = Self.draw(shape, &random) else { continue }
            drawn += 1
            let result: SpireSolverResult = try ColorAlchemySpiresSolver.solve(level, budget: 1_000_000)
            switch result {
            case .solved(let witness), .trivial(let witness):
                lines.append("solved work=\(witness.work) cert=\(witness.certificate?.entries.count ?? -1) "
                             + "count=\(witness.solvingStackings) moves=\(witness.moveCount)")
            case .unsolvable(let work, _):
                lines.append("unsolvable work=\(work)")
            case .undecided(let work):
                lines.append("undecided work=\(work)")
            }
        }
        print("PROBE \(shape.name) drawn=\(drawn) attempts=\(attempts)\n  " + lines.joined(separator: "\n  "))
        #expect(drawn > 0)
    }
}
