// ErosionPainterFixtures — feature 521 (R02-G23-01) T-R02G2301-002 (SC-R02G2301-001 … 004). Seeded Erosion Painter
// levels with known winning arrangements. A fixture draws a table-land of 5 … 10 by 5 … 10 cells sloping toward one
// outlet on the bottom edge (height floor + 2 + the Manhattan distance to the outlet + a seeded bump of 0 … 1; the
// outlet at floor + 0 … 1), 3 … 6 editable cells, a winning arrangement of 0 … 3 edits (−2, −1 or +1) and 1 … 3 placed
// clouds, rain 2 … 6, rate 1 … 3, capacity rate … 6 and 2 … 6 epochs, with no fixed rain. It runs that arrangement on
// a probe level (no ridges, no basin, a placeholder canyon) and takes the canyon from wet cells of the last epoch's
// drainage paths that drain toward a neighbour on the final heights (target = final drain and final height), always
// including the cell whose final height differs most from its level height; the depth tolerance stays below that
// difference, so the start (no edits, no clouds: no rain at all, no change) misses it. Ridges (0 … 2) are cells that
// are neither editable nor canyon, guarded at their lowest height over the run; basin cells (0 … 2) are cells that
// never were a pit receiving water. The real level is built with the "already won" rule, and the winning arrangement is
// re-run; a draw that fails is skipped within a bounded loop, so the generator stays deterministic. Explicit types,
// plain loops.
import Foundation
import VisualCoreSimulation
@testable import ErosionPainterCore

/// A seeded level with its known winning arrangement.
struct ErosionPainterFixture: Sendable {
    /// The level.
    let level: ErosionPainterLevel
    /// The winning arrangement.
    let winning: ErosionPainterArrangement

    /// The fixture seed of the feature.
    static let seed: UInt64 = 2_521

    /// The number of arrangement actions that reach the winning arrangement (one per edit: a raise, a lower or a
    /// spillway; one per cloud).
    var winningActions: Int { winning.edits.count + winning.clouds.count }

    /// The arrangement actions that reach ``winning`` from the start — for each edit in cell order its raises (+1 each)
    /// or its spillways (−2 each) and a lower for an odd remainder, then a rain per cloud in cell order — followed by
    /// `.run`.
    var actions: [ErosionPainterAction] {
        var list: [ErosionPainterAction] = []
        for edit in winning.edits {
            if edit.delta > 0 {
                for _ in 0..<edit.delta { list.append(.raise(edit.cell)) }
            } else {
                let depth: Int = -edit.delta
                for _ in 0..<(depth / 2) { list.append(.spillway(edit.cell)) }
                if depth % 2 == 1 { list.append(.lower(edit.cell)) }
            }
        }
        for cloud in winning.clouds { list.append(.rain(cloud)) }
        list.append(.run)
        return list
    }

    /// `count` fixtures from `seed`, in order (fewer only if the bounded number of draws runs out).
    static func all(count: Int, seed: UInt64 = seed) -> [ErosionPainterFixture] {
        var random = SeededRandom(seed: seed)
        var fixtures: [ErosionPainterFixture] = []
        var draws = 0
        while fixtures.count < count && draws < count * 40 {
            draws += 1
            if let fixture = make(&random, index: fixtures.count) { fixtures.append(fixture) }
        }
        return fixtures
    }

    /// One fixture, or nil when the draw does not qualify.
    static func make(_ random: inout SeededRandom, index: Int) -> ErosionPainterFixture? {
        typealias Cell = ErosionPainterCell
        let width: Int = random.int(5...10)
        let height: Int = random.int(5...10)
        let floor: Int = random.int(0...3)
        let ceiling: Int = min(60, floor + random.int(24...30))
        let outlet = Cell(column: random.int(1...(width - 2)), row: height - 1)
        var heights: [[Int]] = []
        for row in 0..<height {
            var line: [Int] = []
            for column in 0..<width {
                let distance: Int = abs(column - outlet.column) + (height - 1 - row)
                var value: Int = floor + 2 + distance + random.int(0...1)
                if column == outlet.column && row == outlet.row { value = floor + random.int(0...1) }
                line.append(min(ceiling, value))
            }
            heights.append(line)
        }
        var taken: Set<Cell> = [outlet]
        func freeCell(_ random: inout SeededRandom) -> Cell? {
            for _ in 0..<64 {
                let cell = Cell(column: random.int(0...(width - 1)), row: random.int(0...(height - 1)))
                if !taken.contains(cell) {
                    taken.insert(cell)
                    return cell
                }
            }
            return nil
        }
        var editable: [Cell] = []
        for _ in 0..<random.int(3...6) {
            guard let cell = freeCell(&random) else { return nil }
            editable.append(cell)
        }
        var edits: [ErosionPainterEdit] = []
        let editCount: Int = random.int(0...3)
        for i in 0..<editCount {
            let cell = editable[i]
            let choices: [Int] = [-2, -1, 1]
            let delta: Int = choices[random.int(0...2)]
            let value: Int = heights[cell.row][cell.column] + delta
            if value >= floor && value <= ceiling { edits.append(ErosionPainterEdit(cell: cell, delta: delta)) }
        }
        var cloudTaken: Set<Cell> = [outlet]
        var clouds: [Cell] = []
        let cloudCount: Int = random.int(1...3)
        var tries = 0
        while clouds.count < cloudCount && tries < 64 {
            tries += 1
            let cell = Cell(column: random.int(0...(width - 1)), row: random.int(0...(height - 2)))
            if !cloudTaken.contains(cell) {
                cloudTaken.insert(cell)
                clouds.append(cell)
            }
        }
        guard !clouds.isEmpty else { return nil }
        let reserve: Int = random.int(3...8)
        let maxClouds: Int = min(6, clouds.count + random.int(0...1))
        let rainAmount: Int = random.int(2...6)
        let erosionRate: Int = random.int(1...3)
        let capacity: Int = random.int(erosionRate...6)
        let epochs: Int = random.int(2...6)
        let placeholder = ErosionPainterCanyonCell(cell: Cell(column: 0, row: 0), drain: .east, targetHeight: floor)
        guard let probe = try? ErosionPainterLevel(
            id: "probe", seed: 0, difficulty: 1, width: width, height: height, heights: heights, floor: floor,
            ceiling: ceiling, outlets: [outlet], ridges: [], basin: [], canyon: [placeholder], drainageTolerance: 0,
            depthTolerance: 0, editable: editable, reserve: reserve, maxClouds: maxClouds, fixedRain: [],
            rainAmount: rainAmount, erosionRate: erosionRate, capacity: capacity, epochs: epochs, budget: 24,
            tutorial: false, refusingAWin: false) else { return nil }
        let winning = ErosionPainterArrangement(edits: edits, clouds: clouds)
        let report = ErosionPainterErosion.report(probe, arrangement: winning)
        guard let last = report.epochs.last, report.epochs.count == epochs else { return nil }

        // The canyon: wet cells of the last epoch draining toward a neighbour on the final heights.
        var wet: [ErosionPainterCanyonCell] = []
        var bestChange = 0
        var bestIndex = -1
        for row in 0..<height {
            for column in 0..<width {
                guard last.flow[row][column] > 0 else { continue }
                guard case let .toward(direction) = report.finalDrains[row][column] else { continue }
                let target: Int = report.finalHeights[row][column]
                guard target >= floor && target <= ceiling else { continue }
                let change: Int = abs(target - heights[row][column])
                if change > bestChange {
                    bestChange = change
                    bestIndex = wet.count
                }
                wet.append(ErosionPainterCanyonCell(cell: Cell(column: column, row: row), drain: direction,
                                                    targetHeight: target))
            }
        }
        guard bestIndex >= 0 else { return nil }
        var canyon: [ErosionPainterCanyonCell] = [wet[bestIndex]]
        let canyonCount: Int = min(wet.count, random.int(1...5))
        var canyonTries = 0
        while canyon.count < canyonCount && canyonTries < 64 {
            canyonTries += 1
            let pick = wet[random.int(0...(wet.count - 1))]
            var present = false
            for c in canyon where c.cell == pick.cell { present = true }
            if !present { canyon.append(pick) }
        }
        let depthTolerance: Int = random.int(0...min(2, bestChange - 1))
        let drainageTolerance: Int = random.int(0...1)
        var canyonCells: Set<Cell> = []
        for c in canyon { canyonCells.insert(c.cell) }

        // The lowest height of every cell over the run (start and after every epoch).
        var lowest: [[Int]] = report.finalHeights
        for epoch in report.epochs {
            for row in 0..<height {
                for column in 0..<width { lowest[row][column] = min(lowest[row][column], epoch.heights[row][column]) }
            }
        }
        // Cells that were a pit receiving water in some epoch.
        var flooded: Set<Cell> = []
        for epoch in report.epochs {
            for row in 0..<height {
                for column in 0..<width where epoch.drains[row][column] == .pit && epoch.flow[row][column] > 0 {
                    flooded.insert(Cell(column: column, row: row))
                }
            }
        }
        let editableSet = Set(editable)
        var ridges: [ErosionPainterRidge] = []
        var ridgeCells: Set<Cell> = []
        let ridgeCount: Int = random.int(0...2)
        var ridgeTries = 0
        while ridges.count < ridgeCount && ridgeTries < 32 {
            ridgeTries += 1
            let cell = Cell(column: random.int(0...(width - 1)), row: random.int(0...(height - 1)))
            if cell == outlet || editableSet.contains(cell) || canyonCells.contains(cell)
                || ridgeCells.contains(cell) { continue }
            let guardHeight: Int = lowest[cell.row][cell.column]
            guard guardHeight >= floor && guardHeight <= ceiling else { continue }
            ridgeCells.insert(cell)
            ridges.append(ErosionPainterRidge(cell: cell, guardHeight: guardHeight))
        }
        var basin: [Cell] = []
        let basinCount: Int = random.int(0...2)
        var basinTries = 0
        while basin.count < basinCount && basinTries < 32 {
            basinTries += 1
            let cell = Cell(column: random.int(0...(width - 1)), row: random.int(0...(height - 1)))
            if cell == outlet || ridgeCells.contains(cell) || flooded.contains(cell) || basin.contains(cell) {
                continue
            }
            basin.append(cell)
        }
        let actions: Int = edits.count + clouds.count
        let budget: Int = max(1, min(24, actions + random.int(0...2)))
        guard let level = try? ErosionPainterLevel(
            id: "fixture-\(index)", seed: UInt64(index), difficulty: 1 + index % 5, width: width, height: height,
            heights: heights, floor: floor, ceiling: ceiling, outlets: [outlet], ridges: ridges, basin: basin,
            canyon: canyon, drainageTolerance: drainageTolerance, depthTolerance: depthTolerance,
            editable: editable, reserve: reserve, maxClouds: maxClouds, fixedRain: [], rainAmount: rainAmount,
            erosionRate: erosionRate, capacity: capacity, epochs: epochs, budget: budget,
            tutorial: index % 4 == 0) else { return nil }
        guard ErosionPainterErosion.report(level, arrangement: winning).wins else { return nil }
        return ErosionPainterFixture(level: level, winning: winning)
    }
}
