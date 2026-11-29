// CrystalQuarryRockTests — feature 531 (R02-G24-01) T-R02G2401-003 (FR-R02G2401-001, 003, 004, 005, 014;
// SC-R02G2401-003, 004). An independent reimplementation of the law of one commit, written from the specification's
// clarifications (Q1 … Q5) and data-model.md ("The law of one commit") only: chunk membership (least Δc² + Δr², ties
// to the lower seed index); plane sides (side value r, c, c + r or c − r below the offset is the low side); splits in
// plan order dividing the piece holding the named cell into its two sides (nothing divides when a side is empty), cost
// = the edge-adjacent pairs of that piece on different sides; pieces named by their first cell in (row, column) order;
// seam crossing (both nodes in the split piece, on different sides); exposure (row 0 under the open face, or beside a
// cell of a lifted piece; the side walls and the bed never open); support (a remaining piece holding a row H − 1 cell,
// or sharing an edge with a supported remaining piece); and the judge: per split `energy` (cost above the energy left
// before it) then `gem` (the first critical seam crossed), then lifts in ascending piece-name order (`gem`, the first
// critical node by index), then `collapse` (the first unsupported remaining piece by name), then `buried` (the first
// target in (row, column) order not exposed), otherwise won. Pieces are tracked as private Int labels; names are
// derived by scanning, never stored. Compared with the kernel's report on 500 seeded runs (the feature's fixtures with
// their winning plans, plans perturbed with seed 2_536 and levels with varied energy and critical marks): the chunk
// and piece maps, piece names, every step (piece, plane, cost, energy before, crossed seams) and the kernel's public
// `cost` and `sides` on the pieces before it, the energy spent and left, the lifted and supported pieces, the support
// graph, the exposed nodes and seams and the first failure (hence the outcome) equal. Hand cases: a split cost one unit
// either side of the energy left, a cut one cell either side of a critical seam, a lift one piece either side of
// collapse, ties in chunk membership, each plane direction's side rule at its extreme offsets, piece names moving to
// the high side, a target exposed only through the open face, and the side walls and bed never open. Explicit types,
// plain loops; each test well under 10 s; no wall-clock asserts.
//
// The hand level is 8 × 5 with seeds (1, 0), (5, 0), (1, 4), (5, 4): column 3 and row 2 are equidistant and go to the
// lower seed index, so its chunks are top-left c 0 … 3 × r 0 … 2 named (0, 0), top-right c 4 … 7 × r 0 … 2 named
// (4, 0), and the two bottom chunks (seeds 2 and 3, rows 3 … 4) are bedrock. Nodes: the target (1, 2), plain (2, 2) and
// (5, 1) (critical on request); seams (1, 2)–(2, 2) (critical on request) and (2, 2)–(5, 1). Its winning plan splits
// (0, 0) by horizontal 2 (cost 4) and lifts the top block (0, 0), opening the target from the north.
import Foundation
import XCTest
import VisualCoreSimulation
@testable import CrystalQuarryCore

/// Shorthand for a cell.
private typealias Cell = CrystalQuarryCell

/// Whether `a` comes before `b` in (row, column) order (the reference's own comparison).
private func before(_ a: Cell, _ b: Cell) -> Bool {
    if a.row != b.row { return a.row < b.row }
    return a.column < b.column
}

/// Sorts cells in (row, column) order with a plain insertion sort.
private func sortedCells(_ cells: [Cell]) -> [Cell] {
    var out: [Cell] = []
    for cell in cells {
        var position: Int = out.count
        while position > 0 && before(cell, out[position - 1]) { position -= 1 }
        out.insert(cell, at: position)
    }
    return out
}

/// One planned split of the reference.
private struct ReferenceStep: Equatable {
    /// The name of the piece the split divides (the piece holding the planned cell, before the split).
    var piece: Cell
    /// The plane.
    var plane: CrystalQuarryPlane
    /// The separated edge-adjacent pairs.
    var cost: Int
    /// The energy left before the split.
    var energyBefore: Int
    /// The seams crossed, ascending.
    var crossed: [Int]
    /// The low and high side sizes.
    var low: Int
    /// The high side size.
    var high: Int
}

/// The reference's report of one plan.
private struct ReferenceReport {
    /// The chunk of every cell, [row][column].
    var chunks: [[Int]] = []
    /// The piece name of every cell after the splits, [row][column].
    var pieces: [[Cell]] = []
    /// The piece-name grid before each split, in plan order.
    var piecesBefore: [[[Cell]]] = []
    /// Every piece name after the splits, ascending.
    var names: [Cell] = []
    /// The splits.
    var steps: [ReferenceStep] = []
    /// Σ costs.
    var spent: Int = 0
    /// Energy − spent.
    var left: Int = 0
    /// The lifted piece names, ascending.
    var lifted: [Cell] = []
    /// The supported remaining piece names, ascending.
    var supported: [Cell] = []
    /// The adjacency of the remaining pieces, pairs ascending.
    var graph: [[Cell]] = []
    /// The exposure grid.
    var exposure: [[Bool]] = []
    /// The exposed nodes (outside lifted pieces), ascending.
    var exposedNodes: [Int] = []
    /// The seams with both nodes exposed, ascending.
    var exposedSeams: [Int] = []
    /// The first failure, nil when won.
    var failure: CrystalQuarryFailure?
}

/// The rock of the reference: every cell's piece as a private Int label.
private struct ReferenceRock {
    /// The lattice width.
    let width: Int
    /// The lattice height.
    let height: Int
    /// Every cell's label, [row][column]; the starting labels are the chunk (seed) indices.
    var labels: [[Int]]
    /// The next unused label.
    var nextLabel: Int

    /// The starting rock of `level`: one label per chunk.
    init(_ level: CrystalQuarryLevel) {
        width = level.width
        height = level.height
        labels = ReferenceRock.chunks(width: level.width, height: level.height, seeds: level.seeds)
        nextLabel = level.seeds.count
    }

    /// Every cell's chunk: the seed of least Δc² + Δr², a tie kept by the lower (earlier) seed index.
    static func chunks(width: Int, height: Int, seeds: [Cell]) -> [[Int]] {
        var grid: [[Int]] = []
        for row in 0..<height {
            var line: [Int] = []
            for column in 0..<width {
                var best: Int = 0
                var bestDistance: Int = Int.max
                for index in 0..<seeds.count {
                    let dc: Int = column - seeds[index].column
                    let dr: Int = row - seeds[index].row
                    let distance: Int = dc * dc + dr * dr
                    if distance < bestDistance {
                        bestDistance = distance
                        best = index
                    }
                }
                line.append(best)
            }
            grid.append(line)
        }
        return grid
    }

    /// The side value of (column, row) for `direction`: r, c, c + r or c − r.
    static func sideValue(_ direction: CrystalQuarryCleavage, column: Int, row: Int) -> Int {
        switch direction {
        case .horizontal: return row
        case .vertical: return column
        case .rising: return column + row
        case .falling: return column - row
        }
    }

    /// Whether (column, row) lies on the low side of `plane`.
    static func isLow(_ plane: CrystalQuarryPlane, column: Int, row: Int) -> Bool {
        sideValue(plane.direction, column: column, row: row) < plane.offset
    }

    /// Whether `cell` is on the lattice.
    func inside(_ cell: Cell) -> Bool {
        cell.column >= 0 && cell.column < width && cell.row >= 0 && cell.row < height
    }

    /// The label holding `cell`, or nil off the lattice.
    func label(_ cell: Cell) -> Int? {
        inside(cell) ? labels[cell.row][cell.column] : nil
    }

    /// The name of every label: its first cell in (row, column) order (a row-major scan).
    func labelNames() -> [Int: Cell] {
        var names: [Int: Cell] = [:]
        for row in 0..<height {
            for column in 0..<width where names[labels[row][column]] == nil {
                names[labels[row][column]] = Cell(column: column, row: row)
            }
        }
        return names
    }

    /// The piece-name grid, [row][column].
    func nameGrid() -> [[Cell]] {
        let names: [Int: Cell] = labelNames()
        var grid: [[Cell]] = []
        for row in 0..<height {
            var line: [Cell] = []
            for column in 0..<width { line.append(names[labels[row][column]] ?? Cell(column: -1, row: -1)) }
            grid.append(line)
        }
        return grid
    }

    /// The name of the piece holding `cell`, or nil off the lattice.
    func name(_ cell: Cell) -> Cell? {
        guard let held = label(cell) else { return nil }
        for row in 0..<height {
            for column in 0..<width where labels[row][column] == held { return Cell(column: column, row: row) }
        }
        return nil
    }

    /// The low size, high size and cost of splitting the piece holding `cell` by `plane` (zeros off the lattice).
    func measure(_ cell: Cell, _ plane: CrystalQuarryPlane) -> (low: Int, high: Int, cost: Int) {
        guard let held = label(cell) else { return (0, 0, 0) }
        var low: Int = 0
        var high: Int = 0
        var cost: Int = 0
        for row in 0..<height {
            for column in 0..<width where labels[row][column] == held {
                let here: Bool = ReferenceRock.isLow(plane, column: column, row: row)
                if here { low += 1 } else { high += 1 }
                if column + 1 < width && labels[row][column + 1] == held
                    && ReferenceRock.isLow(plane, column: column + 1, row: row) != here { cost += 1 }
                if row + 1 < height && labels[row + 1][column] == held
                    && ReferenceRock.isLow(plane, column: column, row: row + 1) != here { cost += 1 }
            }
        }
        return (low, high, cost)
    }

    /// The seams crossed by splitting the piece holding `cell` by `plane`: both nodes in it on different sides.
    func crossed(_ level: CrystalQuarryLevel, _ cell: Cell, _ plane: CrystalQuarryPlane) -> [Int] {
        guard let held = label(cell) else { return [] }
        var out: [Int] = []
        for index in 0..<level.seams.count {
            let p: Cell = level.nodes[level.seams[index].a].cell
            let q: Cell = level.nodes[level.seams[index].b].cell
            guard label(p) == held && label(q) == held else { continue }
            let lowP: Bool = ReferenceRock.isLow(plane, column: p.column, row: p.row)
            let lowQ: Bool = ReferenceRock.isLow(plane, column: q.column, row: q.row)
            if lowP != lowQ { out.append(index) }
        }
        return out
    }

    /// Divides the piece holding `cell` by `plane` (the high side takes a new label); nothing when a side is empty.
    mutating func divide(_ cell: Cell, _ plane: CrystalQuarryPlane) {
        guard let held = label(cell) else { return }
        let sizes: (low: Int, high: Int, cost: Int) = measure(cell, plane)
        guard sizes.low > 0 && sizes.high > 0 else { return }
        let fresh: Int = nextLabel
        nextLabel += 1
        for row in 0..<height {
            for column in 0..<width where labels[row][column] == held
                && !ReferenceRock.isLow(plane, column: column, row: row) {
                labels[row][column] = fresh
            }
        }
    }
}

/// The independent reference of the law of one commit.
private enum QuarryReference {
    /// The four neighbour offsets, N, E, S, W.
    static let steps: [(Int, Int)] = [(0, -1), (1, 0), (0, 1), (-1, 0)]

    /// The report of `plan` on `level`.
    static func report(_ level: CrystalQuarryLevel, _ plan: CrystalQuarryPlan) -> ReferenceReport {
        var out = ReferenceReport()
        var rock = ReferenceRock(level)
        out.chunks = rock.labels
        let width: Int = level.width
        let height: Int = level.height

        // 2. Splits in plan order.
        var left: Int = level.energy
        for index in 0..<plan.splits.count {
            let split: CrystalQuarrySplit = plan.splits[index]
            out.piecesBefore.append(rock.nameGrid())
            let sizes: (low: Int, high: Int, cost: Int) = rock.measure(split.piece, split.plane)
            let crossed: [Int] = rock.crossed(level, split.piece, split.plane)
            let name: Cell = rock.name(split.piece) ?? split.piece
            out.steps.append(ReferenceStep(piece: split.piece, plane: split.plane, cost: sizes.cost,
                                           energyBefore: left, crossed: crossed, low: sizes.low, high: sizes.high))
            if out.failure == nil && sizes.cost > left {
                out.failure = .energy(step: index, plane: split.plane, piece: name, cost: sizes.cost,
                                      energyLeft: left)
            }
            if out.failure == nil {
                for seam in crossed where level.seams[seam].critical {
                    out.failure = .cleaved(step: index, seam: seam)
                    break
                }
            }
            left -= sizes.cost
            out.spent += sizes.cost
            rock.divide(split.piece, split.plane)
        }
        out.left = left
        out.pieces = rock.nameGrid()
        let names: [Int: Cell] = rock.labelNames()
        var allNames: [Cell] = []
        for (_, name) in names { allNames.append(name) }
        out.names = sortedCells(allNames)

        // 3. Lifts in ascending name order.
        var liftedLabels: Set<Int> = []
        var liftedNames: [Cell] = []
        for name in plan.lifts {
            guard let held = rock.label(name), !liftedLabels.contains(held) else { continue }
            liftedLabels.insert(held)
            liftedNames.append(names[held] ?? name)
        }
        out.lifted = sortedCells(liftedNames)
        if out.failure == nil {
            search: for name in out.lifted {
                let held: Int? = rock.label(name)
                for node in 0..<level.nodes.count where level.nodes[node].kind != .plain
                    && rock.label(level.nodes[node].cell) == held {
                    out.failure = .carried(piece: name, node: node)
                    break search
                }
            }
        }

        // 4. Support among the remaining pieces.
        var supported: Set<Int> = []
        for column in 0..<width where !liftedLabels.contains(rock.labels[height - 1][column]) {
            supported.insert(rock.labels[height - 1][column])
        }
        var changed: Bool = true
        while changed {
            changed = false
            for row in 0..<height {
                for column in 0..<width {
                    let a: Int = rock.labels[row][column]
                    if liftedLabels.contains(a) { continue }
                    for offset in [(1, 0), (0, 1)] {
                        let c: Int = column + offset.0
                        let r: Int = row + offset.1
                        guard c < width && r < height else { continue }
                        let b: Int = rock.labels[r][c]
                        if b == a || liftedLabels.contains(b) { continue }
                        if supported.contains(a) && !supported.contains(b) {
                            supported.insert(b)
                            changed = true
                        } else if supported.contains(b) && !supported.contains(a) {
                            supported.insert(a)
                            changed = true
                        }
                    }
                }
            }
        }
        var supportedNames: [Cell] = []
        for held in supported { if let name = names[held] { supportedNames.append(name) } }
        out.supported = sortedCells(supportedNames)
        if out.failure == nil {
            for name in out.names {
                guard let held = rock.label(name) else { continue }
                if !liftedLabels.contains(held) && !supported.contains(held) {
                    out.failure = .collapse(piece: name)
                    break
                }
            }
        }

        // The support graph: edge-adjacent remaining pieces, pairs [a, b] with a before b, ascending.
        var pairs: [[Cell]] = []
        for row in 0..<height {
            for column in 0..<width {
                let a: Int = rock.labels[row][column]
                if liftedLabels.contains(a) { continue }
                for offset in [(1, 0), (0, 1)] {
                    let c: Int = column + offset.0
                    let r: Int = row + offset.1
                    guard c < width && r < height else { continue }
                    let b: Int = rock.labels[r][c]
                    if b == a || liftedLabels.contains(b) { continue }
                    guard let na = names[a], let nb = names[b] else { continue }
                    let pair: [Cell] = before(na, nb) ? [na, nb] : [nb, na]
                    if !pairs.contains(pair) { pairs.append(pair) }
                }
            }
        }
        var sortedPairs: [[Cell]] = []
        for pair in pairs {
            var position: Int = sortedPairs.count
            while position > 0 {
                let other: [Cell] = sortedPairs[position - 1]
                let earlier: Bool = before(pair[0], other[0]) || (pair[0] == other[0] && before(pair[1], other[1]))
                if !earlier { break }
                position -= 1
            }
            sortedPairs.insert(pair, at: position)
        }
        out.graph = sortedPairs

        // 5. Exposure: row 0 or beside a lifted cell; outside the lattice is wall.
        var exposure: [[Bool]] = []
        for row in 0..<height {
            var line: [Bool] = []
            for column in 0..<width {
                var open: Bool = row == 0
                for step in steps {
                    let c: Int = column + step.0
                    let r: Int = row + step.1
                    if c >= 0 && c < width && r >= 0 && r < height && liftedLabels.contains(rock.labels[r][c]) {
                        open = true
                    }
                }
                line.append(open)
            }
            exposure.append(line)
        }
        out.exposure = exposure
        var exposedSet: Set<Int> = []
        for node in 0..<level.nodes.count {
            let cell: Cell = level.nodes[node].cell
            if !liftedLabels.contains(rock.labels[cell.row][cell.column]) && exposure[cell.row][cell.column] {
                exposedSet.insert(node)
                out.exposedNodes.append(node)
            }
        }
        for seam in 0..<level.seams.count
        where exposedSet.contains(level.seams[seam].a) && exposedSet.contains(level.seams[seam].b) {
            out.exposedSeams.append(seam)
        }
        if out.failure == nil {
            var targets: [Cell] = []
            for node in level.nodes where node.kind == .target { targets.append(node.cell) }
            for cell in sortedCells(targets) {
                var index: Int = 0
                for node in 0..<level.nodes.count where level.nodes[node].cell == cell { index = node }
                if !exposedSet.contains(index) {
                    out.failure = .buried(node: index)
                    break
                }
            }
        }
        return out
    }

    /// The differences between the kernel's report (and its public helpers) and the reference.
    static func differences(_ level: CrystalQuarryLevel, _ plan: CrystalQuarryPlan, _ report: CrystalQuarryReport,
                            _ ref: ReferenceReport) -> [String] {
        var diffs: [String] = []
        if report.chunks != ref.chunks { diffs.append("chunks") }
        if CrystalQuarryRock.chunks(level) != ref.chunks { diffs.append("chunks helper") }
        if report.pieces != ref.pieces { diffs.append("pieces") }
        if CrystalQuarryRock.pieces(level, splits: plan.splits) != ref.pieces { diffs.append("pieces helper") }
        if report.pieceNames != ref.names { diffs.append("piece names") }
        if report.steps.count != ref.steps.count {
            diffs.append("step count \(report.steps.count) vs \(ref.steps.count)")
        } else {
            for index in 0..<ref.steps.count {
                let mine: ReferenceStep = ref.steps[index]
                let step: CrystalQuarryStep = report.steps[index]
                if step.index != index { diffs.append("step \(index) index") }
                if step.split.piece != mine.piece || step.split.plane != mine.plane {
                    diffs.append("step \(index) split")
                }
                if step.cost != mine.cost { diffs.append("step \(index) cost \(step.cost) vs \(mine.cost)") }
                if step.energyBefore != mine.energyBefore { diffs.append("step \(index) energy before") }
                if step.crossedSeams != mine.crossed { diffs.append("step \(index) crossed seams") }
                let grid: [[Cell]] = ref.piecesBefore[index]
                if CrystalQuarryRock.cost(mine.plane, piece: mine.piece, pieces: grid) != mine.cost {
                    diffs.append("step \(index) cost helper")
                }
                let parts = CrystalQuarryRock.sides(mine.plane, piece: mine.piece, pieces: grid)
                if parts.low.count != mine.low || parts.high.count != mine.high {
                    diffs.append("step \(index) sides helper")
                }
            }
        }
        if report.energySpent != ref.spent { diffs.append("energy spent \(report.energySpent) vs \(ref.spent)") }
        if report.energyLeft != ref.left { diffs.append("energy left \(report.energyLeft) vs \(ref.left)") }
        if report.lifted != ref.lifted { diffs.append("lifted") }
        if report.supported != ref.supported { diffs.append("supported") }
        if report.supportGraph != ref.graph { diffs.append("support graph") }
        if report.exposedNodes != ref.exposedNodes { diffs.append("exposed nodes") }
        if report.exposedSeams != ref.exposedSeams { diffs.append("exposed seams") }
        if report.failure != ref.failure {
            diffs.append("failure \(String(describing: report.failure)) vs \(String(describing: ref.failure))")
        }
        if report.wins != (ref.failure == nil) { diffs.append("outcome") }
        return diffs
    }
}

final class CrystalQuarryRockTests: XCTestCase {
    typealias Cell = CrystalQuarryCell
    typealias Level = CrystalQuarryLevel
    typealias Plane = CrystalQuarryPlane
    typealias Node = CrystalQuarryNode
    typealias Seam = CrystalQuarrySeam
    typealias Split = CrystalQuarrySplit
    typealias Plan = CrystalQuarryPlan

    // MARK: Seeded comparison

    /// A random plan on `level` built with the reference rock: `splitCount` distinct splits of non-bedrock pieces with
    /// both sides non-empty (named by the piece name when planned), then `liftCount` distinct lifts of non-bedrock
    /// pieces after the splits; `base` splits are planned first.
    private static func randomPlan(_ level: Level, base: [Split], splitCount: Int, liftCount: Int,
                                   _ random: inout SeededRandom) -> Plan {
        var rock = ReferenceRock(level)
        let chunks: [[Int]] = ReferenceRock.chunks(width: level.width, height: level.height, seeds: level.seeds)
        var splits: [Split] = []
        for split in base {
            splits.append(split)
            rock.divide(split.piece, split.plane)
        }
        var tries: Int = 0
        var added: Int = 0
        while added < splitCount && tries < 40 {
            tries += 1
            let cell = Cell(column: random.int(0...(level.width - 1)), row: random.int(0...(level.height - 1)))
            if level.bedrock.contains(chunks[cell.row][cell.column]) { continue }
            let plane: Plane = level.planes[random.int(0...(level.planes.count - 1))]
            guard let name = rock.name(cell) else { continue }
            let split = Split(piece: name, plane: plane)
            if splits.contains(split) { continue }
            let sizes: (low: Int, high: Int, cost: Int) = rock.measure(name, plane)
            if sizes.low == 0 || sizes.high == 0 { continue }
            rock.divide(name, plane)
            splits.append(split)
            added += 1
        }
        var lifts: [Cell] = []
        tries = 0
        while lifts.count < liftCount && tries < 40 {
            tries += 1
            let cell = Cell(column: random.int(0...(level.width - 1)), row: random.int(0...(level.height - 1)))
            if level.bedrock.contains(chunks[cell.row][cell.column]) { continue }
            guard let name = rock.name(cell) else { continue }
            if !lifts.contains(name) { lifts.append(name) }
        }
        return Plan(splits: splits, lifts: lifts)
    }

    /// `level` with a random energy in 1 … `maxEnergy` and random critical marks on its plain/critical nodes and seams
    /// (targets stay targets), or nil when the variation is refused.
    private static func varied(_ level: Level, maxEnergy: Int, _ random: inout SeededRandom) -> Level? {
        var nodes: [Node] = []
        for node in level.nodes {
            if node.kind == .target || random.int(0...2) != 0 {
                nodes.append(node)
            } else {
                nodes.append(Node(cell: node.cell, kind: node.kind == .plain ? .critical : .plain))
            }
        }
        var seams: [Seam] = []
        for seam in level.seams {
            let critical: Bool = random.int(0...2) == 0 ? !seam.critical : seam.critical
            seams.append(Seam(a: seam.a, b: seam.b, critical: critical))
        }
        let energy: Int = random.int(1...max(1, min(99, maxEnergy)))
        return try? Level(id: level.id, seed: level.seed, difficulty: level.difficulty, width: level.width,
                          height: level.height, seeds: level.seeds, bedrock: level.bedrock, nodes: nodes,
                          seams: seams, planes: level.planes, energy: energy, budget: level.budget,
                          tutorial: level.tutorial)
    }

    /// 500 seeded runs: the fixtures with their winning plans (mode 0), the winning plan with extra splits (1), the
    /// winning splits with random lifts (2), random plans (3), and varied levels with the winning or a random plan (4);
    /// every map, cost, exposure, support value and the first failure equal the reference.
    func testFiveHundredSeededRunsEqualTheIndependentReference() {
        let fixtures: [CrystalQuarryFixture] = CrystalQuarryFixture.all(count: 100)
        XCTAssertFalse(fixtures.isEmpty, "the fixtures exist")
        guard !fixtures.isEmpty else { return }
        var random = SeededRandom(seed: 2_536)
        var runs: Int = 0
        var attempts: Int = 0
        var mismatches: [String] = []
        var codes: [String: Int] = [:]
        while runs < 500 && attempts < 5_000 {
            let fixture: CrystalQuarryFixture = fixtures[attempts % fixtures.count]
            let mode: Int = attempts % 5
            attempts += 1
            var level: Level = fixture.level
            var plan: Plan = fixture.winning
            if mode == 1 {
                plan = Self.randomPlan(level, base: fixture.winning.splits, splitCount: random.int(1...2),
                                       liftCount: 0, &random)
                // Keep the winning lifts whose pieces the extra splits left whole (no split of a lifted piece).
                let earlier: [[Cell]] = ReferenceRock.pieces(level, fixture.winning.splits)
                let later: [[Cell]] = ReferenceRock.pieces(level, plan.splits)
                var kept: [Cell] = []
                for lift in fixture.winning.lifts {
                    var whole: Bool = true
                    for row in 0..<level.height {
                        for column in 0..<level.width
                        where (earlier[row][column] == lift) != (later[row][column] == lift) {
                            whole = false
                        }
                    }
                    if whole { kept.append(lift) }
                }
                plan = Plan(splits: plan.splits, lifts: kept)
            } else if mode == 2 {
                plan = Self.randomPlan(level, base: fixture.winning.splits, splitCount: 0,
                                       liftCount: random.int(1...3), &random)
            } else if mode == 3 {
                plan = Self.randomPlan(level, base: [], splitCount: random.int(0...4), liftCount: random.int(0...3),
                                       &random)
            } else if mode == 4 {
                let cost: Int = QuarryReference.report(level, fixture.winning).spent
                guard let v = Self.varied(level, maxEnergy: cost + 3, &random) else { continue }
                level = v
                if random.int(0...1) == 1 {
                    plan = Self.randomPlan(level, base: [], splitCount: random.int(0...3),
                                           liftCount: random.int(0...2), &random)
                }
            }
            let report: CrystalQuarryReport = CrystalQuarryRock.report(level, plan: plan)
            let ref: ReferenceReport = QuarryReference.report(level, plan)
            var diffs: [String] = QuarryReference.differences(level, plan, report, ref)
            if CrystalQuarryRock.report(level, plan: plan) != report { diffs.append("repeatable") }
            if !diffs.isEmpty && mismatches.count < 5 {
                mismatches.append("run \(runs) (\(level.id), mode \(mode)): " + diffs.joined(separator: "; "))
            }
            if mode == 0 {
                XCTAssertTrue(report.wins, "fixture \(level.id) wins with its plan")
                XCTAssertNil(ref.failure, "the reference agrees fixture \(level.id) wins")
            }
            codes[report.failure?.code ?? "won", default: 0] += 1
            runs += 1
        }
        XCTAssertEqual(runs, 500, "500 runs were drawn")
        XCTAssertEqual(mismatches, [], "kernel and reference disagree")
        XCTAssertGreaterThan(codes["won", default: 0], 0, "the 500 runs include wins: \(codes)")
        XCTAssertGreaterThan(runs - codes["won", default: 0], 0, "the 500 runs include failures: \(codes)")
    }

    // MARK: Hand level

    /// The hand level's seeds, in level order.
    static let handSeeds: [Cell] = [Cell(column: 1, row: 0), Cell(column: 5, row: 0), Cell(column: 1, row: 4),
                                    Cell(column: 5, row: 4)]
    /// Horizontal plane 1.
    static let h1 = Plane(direction: .horizontal, offset: 1)
    /// Horizontal plane 2.
    static let h2 = Plane(direction: .horizontal, offset: 2)
    /// Vertical plane `k`.
    static func vertical(_ k: Int) -> Plane { Plane(direction: .vertical, offset: k) }

    /// The hand level (see the header): energy, the critical marks of seam (target)–(2, 2) and node (5, 1), the target
    /// cell, extra nodes, and the seeds with their bedrock indices.
    static func hand(energy: Int = 99, criticalSeam: Bool = false, criticalNode: Bool = false,
                     target: Cell = Cell(column: 1, row: 2), extra: [Node] = [], seeds: [Cell] = handSeeds,
                     bedrock: [Int] = [2, 3]) throws -> Level {
        var nodes: [Node] = [Node(cell: target, kind: .target),
                             Node(cell: Cell(column: 2, row: 2), kind: .plain),
                             Node(cell: Cell(column: 5, row: 1), kind: criticalNode ? .critical : .plain)]
        for node in extra { nodes.append(node) }
        let seams: [Seam] = [Seam(a: 0, b: 1, critical: criticalSeam), Seam(a: 1, b: 2, critical: false)]
        let planes: [Plane] = [h1, h2, vertical(1), vertical(2), vertical(3),
                               Plane(direction: .falling, offset: 0), Plane(direction: .falling, offset: 1)]
        return try Level(id: "hand", seed: 1, difficulty: 1, width: 8, height: 5, seeds: seeds, bedrock: bedrock,
                         nodes: nodes, seams: seams, planes: planes, energy: energy, budget: 24, tutorial: false)
    }

    /// The level's index of the node at `cell` (nodes are stored in (row, column) order).
    static func nodeIndex(_ level: Level, _ cell: Cell) -> Int {
        for index in 0..<level.nodes.count where level.nodes[index].cell == cell { return index }
        return -1
    }

    /// The level's index of the seam joining the nodes at `p` and `q`.
    static func seamIndex(_ level: Level, _ p: Cell, _ q: Cell) -> Int {
        let a: Int = nodeIndex(level, p)
        let b: Int = nodeIndex(level, q)
        for index in 0..<level.seams.count {
            let seam: Seam = level.seams[index]
            if (seam.a == a && seam.b == b) || (seam.a == b && seam.b == a) { return index }
        }
        return -1
    }

    /// The kernel's report of `plan`, checked against the reference.
    func judged(_ level: Level, _ plan: Plan, file: StaticString = #filePath,
                line: UInt = #line) -> CrystalQuarryReport {
        let report: CrystalQuarryReport = CrystalQuarryRock.report(level, plan: plan)
        let ref: ReferenceReport = QuarryReference.report(level, plan)
        XCTAssertEqual(QuarryReference.differences(level, plan, report, ref), [], "kernel equals the reference",
                       file: file, line: line)
        return report
    }

    /// The winning plan: split (0, 0) by horizontal 2 (cost 4: four columns) and lift the top block (0, 0).
    static let winning = Plan(splits: [Split(piece: Cell(column: 0, row: 0), plane: h2)],
                              lifts: [Cell(column: 0, row: 0)])

    // MARK: SC-R02G2401-004 — hand cases

    /// A cost equal to the energy left is allowed; one above fails `energy` naming the step, plane, piece, cost and
    /// energy left; with two splits the second is judged against the energy left after the first.
    func testASplitCostOneUnitEitherSideOfTheEnergyLeft() throws {
        let origin = Cell(column: 0, row: 0)
        XCTAssertTrue(judged(try Self.hand(energy: 5), Self.winning).wins)
        let exact: CrystalQuarryReport = judged(try Self.hand(energy: 4), Self.winning)
        XCTAssertTrue(exact.wins, "a cost equal to the energy left is allowed")
        XCTAssertEqual(exact.steps.first?.cost, 4)
        XCTAssertEqual(exact.energyLeft, 0)
        let short: CrystalQuarryReport = judged(try Self.hand(energy: 3), Self.winning)
        XCTAssertEqual(short.failure, .energy(step: 0, plane: Self.h2, piece: origin, cost: 4, energyLeft: 3))
        XCTAssertEqual(short.energyLeft, -1)

        let right = Cell(column: 4, row: 0)
        let two = Plan(splits: [Split(piece: origin, plane: Self.h2), Split(piece: right, plane: Self.h2)],
                       lifts: [origin])
        XCTAssertTrue(judged(try Self.hand(energy: 9), two).wins)
        XCTAssertTrue(judged(try Self.hand(energy: 8), two).wins, "4 + 4 = 8 is allowed")
        let second: CrystalQuarryReport = judged(try Self.hand(energy: 7), two)
        XCTAssertEqual(second.failure, .energy(step: 1, plane: Self.h2, piece: right, cost: 4, energyLeft: 3))
        XCTAssertEqual(second.steps[1].energyBefore, 3)
    }

    /// Vertical planes 1, 2 and 3 across the top-left block: only plane 2 runs between (1, 2) and (2, 2), so only it
    /// crosses their seam (cost 3: three rows each); a critical seam then fails `gem` (cleaved), a plain one does not;
    /// energy is judged before the seam; the seam (2, 2)–(5, 1) leaves the piece and is never crossed.
    func testACutOneCellEitherSideOfACriticalSeam() throws {
        let origin = Cell(column: 0, row: 0)
        let level: Level = try Self.hand(criticalSeam: true)
        let seam: Int = Self.seamIndex(level, Cell(column: 1, row: 2), Cell(column: 2, row: 2))
        XCTAssertGreaterThanOrEqual(seam, 0)
        for k in [1, 3] {
            let split = Split(piece: origin, plane: Self.vertical(k))
            let report: CrystalQuarryReport = judged(level, Plan(splits: [split], lifts: []))
            XCTAssertEqual(report.steps[0].crossedSeams, [], "vertical \(k) leaves both nodes on one side")
            XCTAssertEqual(report.steps[0].cost, 3)
            XCTAssertEqual(report.failure?.code, "buried", "no cut seam, nothing lifted")
        }
        let cut = Plan(splits: [Split(piece: origin, plane: Self.vertical(2))], lifts: [])
        let cleaved: CrystalQuarryReport = judged(level, cut)
        XCTAssertEqual(cleaved.steps[0].crossedSeams, [seam])
        XCTAssertEqual(cleaved.failure, .cleaved(step: 0, seam: seam))
        let plain: CrystalQuarryReport = judged(try Self.hand(criticalSeam: false), cut)
        XCTAssertEqual(plain.steps[0].crossedSeams, [seam], "a plain seam is crossed too")
        XCTAssertEqual(plain.failure?.code, "buried", "but crossing it is no failure")
        let poor: CrystalQuarryReport = judged(try Self.hand(energy: 2, criticalSeam: true), cut)
        XCTAssertEqual(poor.failure, .energy(step: 0, plane: Self.vertical(2), piece: origin, cost: 3, energyLeft: 2))
    }

    /// Split (0, 0) by horizontal 2 into (0, 0) (rows 0 … 1) and (0, 2), and (4, 0) by horizontal 1 into (4, 0) (row
    /// 0) and (4, 1). Lifting (0, 0) wins; lifting (4, 1) alone keeps (4, 0) held by (0, 0) (the target stays buried);
    /// lifting both leaves (4, 0) hanging: `collapse` on (4, 0). With (5, 1) critical, `gem` (carried) comes first.
    func testALiftOnePieceEitherSideOfCollapse() throws {
        let origin = Cell(column: 0, row: 0)
        let top = Cell(column: 4, row: 0)
        let below = Cell(column: 4, row: 1)
        let splits: [Split] = [Split(piece: origin, plane: Self.h2), Split(piece: top, plane: Self.h1)]
        let level: Level = try Self.hand()
        let won: CrystalQuarryReport = judged(level, Plan(splits: splits, lifts: [origin]))
        XCTAssertTrue(won.wins)
        XCTAssertTrue(won.supported.contains(top))
        let held: CrystalQuarryReport = judged(level, Plan(splits: splits, lifts: [below]))
        XCTAssertTrue(held.supported.contains(top), "(4, 0) rests on (3, 0) of the top-left block")
        XCTAssertEqual(held.failure, .buried(node: Self.nodeIndex(level, Cell(column: 1, row: 2))))
        let hanging: CrystalQuarryReport = judged(level, Plan(splits: splits, lifts: [origin, below]))
        XCTAssertFalse(hanging.supported.contains(top))
        XCTAssertEqual(hanging.failure, .collapse(piece: top))
        let critical: Level = try Self.hand(criticalNode: true)
        let carried: CrystalQuarryReport = judged(critical, Plan(splits: splits, lifts: [origin, below]))
        XCTAssertEqual(carried.failure, .carried(piece: below, node: Self.nodeIndex(critical, Cell(column: 5, row: 1))))
    }

    /// Column 3 and row 2 are equidistant between seeds: they go to the lower seed index, so listing the right seeds
    /// first moves column 3 into the right chunk; the four-way tie at (3, 2) goes to seed 0 either way.
    func testTiesInChunkMembershipGoToTheLowerSeedIndex() throws {
        let level: Level = try Self.hand()
        let report: CrystalQuarryReport = judged(level, level.start)
        XCTAssertEqual(report.chunks[0][3], 0, "(3, 0) ties seeds 0 and 1")
        XCTAssertEqual(report.chunks[2][0], 0, "(0, 2) ties seeds 0 and 2")
        XCTAssertEqual(report.chunks[2][3], 0, "(3, 2) ties all four seeds")
        XCTAssertEqual(report.chunks[2][4], 1, "(4, 2) ties seeds 1 and 3")
        XCTAssertEqual(report.pieces[2][3], Cell(column: 0, row: 0))
        XCTAssertEqual(report.pieceNames, [Cell(column: 0, row: 0), Cell(column: 4, row: 0), Cell(column: 0, row: 3),
                                           Cell(column: 4, row: 3)])
        let swapped: [Cell] = [Cell(column: 5, row: 0), Cell(column: 1, row: 0), Cell(column: 5, row: 4),
                               Cell(column: 1, row: 4)]
        let other: Level = try Self.hand(seeds: swapped, bedrock: [2, 3])
        let moved: CrystalQuarryReport = judged(other, other.start)
        XCTAssertEqual(moved.chunks[0][3], 0, "(3, 0) now goes to seed 0 at (5, 0)")
        XCTAssertEqual(moved.chunks[2][3], 0)
        XCTAssertEqual(moved.chunks[2][2], 1, "(2, 2) ties seeds 1 and 3")
        XCTAssertEqual(moved.pieces[0][3], Cell(column: 3, row: 0))
        XCTAssertEqual(moved.pieceNames, [Cell(column: 0, row: 0), Cell(column: 3, row: 0), Cell(column: 0, row: 3),
                                          Cell(column: 3, row: 3)])
    }

    /// Every direction at its least and greatest offset on the whole 8 × 5 lattice as one piece: horizontal 1 and 4,
    /// vertical 1 and 7, rising 1 and 11, falling −3 and 7 each put the expected cells low; one step beyond either end
    /// leaves a side empty and costs nothing.
    func testEachPlaneDirectionsSideRuleAtItsExtremeOffsets() {
        let width: Int = 8
        let height: Int = 5
        let whole = Cell(column: 0, row: 0)
        var grid: [[Cell]] = []
        for _ in 0..<height { grid.append(Array(repeating: whole, count: width)) }
        // (direction, offset, low count, cost)
        let cases: [(CrystalQuarryCleavage, Int, Int, Int)] = [
            (.horizontal, 1, 8, 8), (.horizontal, 4, 32, 8),
            (.vertical, 1, 5, 5), (.vertical, 7, 35, 5),
            (.rising, 1, 1, 2), (.rising, 11, 39, 2),
            (.falling, -3, 1, 2), (.falling, 7, 39, 2)]
        for entry in cases {
            let plane = Plane(direction: entry.0, offset: entry.1)
            let parts = CrystalQuarryRock.sides(plane, piece: whole, pieces: grid)
            var expectedLow: Int = 0
            for row in 0..<height {
                for column in 0..<width {
                    let low: Bool = ReferenceRock.isLow(plane, column: column, row: row)
                    if low { expectedLow += 1 }
                    XCTAssertEqual(plane.isLow(Cell(column: column, row: row)), low,
                                   "\(plane.words) at (\(column), \(row))")
                }
            }
            XCTAssertEqual(expectedLow, entry.2, "reference low side of \(plane.words)")
            XCTAssertEqual(parts.low.count, entry.2, "low side of \(plane.words)")
            XCTAssertEqual(parts.high.count, width * height - entry.2, "high side of \(plane.words)")
            XCTAssertEqual(CrystalQuarryRock.cost(plane, piece: whole, pieces: grid), entry.3, "cost of \(plane.words)")
            let range: ClosedRange<Int> = entry.0.offsets(width: width, height: height)
            XCTAssertTrue(range.contains(entry.1), "\(plane.words) is a legal offset")
        }
        let beyond: [Plane] = [Plane(direction: .horizontal, offset: 0), Plane(direction: .horizontal, offset: 5),
                               Plane(direction: .vertical, offset: 0), Plane(direction: .vertical, offset: 8),
                               Plane(direction: .rising, offset: 0), Plane(direction: .rising, offset: 12),
                               Plane(direction: .falling, offset: -4), Plane(direction: .falling, offset: 8)]
        for plane in beyond {
            let parts = CrystalQuarryRock.sides(plane, piece: whole, pieces: grid)
            XCTAssertTrue(parts.low.isEmpty || parts.high.isEmpty, "\(plane.words) leaves a side empty")
            XCTAssertEqual(CrystalQuarryRock.cost(plane, piece: whole, pieces: grid), 0)
            XCTAssertFalse(plane.direction.offsets(width: width, height: height).contains(plane.offset))
        }
    }

    /// Falling plane 0 across the top-left block puts (0, 1), (0, 2), (1, 2) low (c < r): the low side is named
    /// (0, 1) and the high side keeps (0, 0); cost 4. Falling plane 1 keeps (0, 0) low and names the high side (1, 0).
    func testPieceNamesAreTheFirstCellInRowColumnOrder() throws {
        let level: Level = try Self.hand()
        let origin = Cell(column: 0, row: 0)
        let zero: CrystalQuarryReport = judged(level, Plan(splits: [
            Split(piece: origin, plane: Plane(direction: .falling, offset: 0))], lifts: []))
        XCTAssertEqual(zero.steps[0].cost, 4)
        XCTAssertEqual(zero.pieces[1][0], Cell(column: 0, row: 1))
        XCTAssertEqual(zero.pieces[2][1], Cell(column: 0, row: 1))
        XCTAssertEqual(zero.pieces[0][0], origin)
        XCTAssertEqual(zero.pieces[1][1], origin)
        let one: CrystalQuarryReport = judged(level, Plan(splits: [
            Split(piece: origin, plane: Plane(direction: .falling, offset: 1))], lifts: []))
        XCTAssertEqual(one.pieces[2][2], origin, "c − r = 0 is low")
        XCTAssertEqual(one.pieces[0][1], Cell(column: 1, row: 0))
        XCTAssertEqual(one.pieces[2][3], Cell(column: 1, row: 0))
    }

    /// A second target at (6, 0) is exposed by the open face alone (no lifted neighbour) at the start and in the
    /// winning plan; the start fails `buried` on (1, 2), the next target in (row, column) order.
    func testATargetExposedOnlyThroughTheOpenFace() throws {
        let face = Cell(column: 6, row: 0)
        let level: Level = try Self.hand(extra: [Node(cell: face, kind: .target)])
        let faceIndex: Int = Self.nodeIndex(level, face)
        let start: CrystalQuarryReport = judged(level, level.start)
        XCTAssertEqual(start.exposedNodes, [faceIndex])
        XCTAssertEqual(start.failure, .buried(node: Self.nodeIndex(level, Cell(column: 1, row: 2))))
        let won: CrystalQuarryReport = judged(level, Self.winning)
        XCTAssertTrue(won.wins)
        XCTAssertTrue(won.exposedNodes.contains(faceIndex))
        XCTAssertTrue(won.exposedNodes.contains(Self.nodeIndex(level, Cell(column: 1, row: 2))))
        let pieces: [[Cell]] = CrystalQuarryRock.pieces(level, splits: Self.winning.splits)
        XCTAssertEqual(pieces[0][5], Cell(column: 4, row: 0), "(6, 0)'s neighbours stay in the unlifted (4, 0)")
        XCTAssertEqual(pieces[1][6], Cell(column: 4, row: 0))
    }

    /// The sides and the bed are walls: at the start only row 0 is exposed; a target at (0, 2) on the west wall stays
    /// buried until the block above it is lifted; with the top-right block lifted the bed row stays closed.
    func testSideWallsAndBedAreNeverOpen() throws {
        let wall = Cell(column: 0, row: 2)
        let level: Level = try Self.hand(target: wall)
        let start: CrystalQuarryReport = judged(level, level.start)
        let closed: [[Bool]] = CrystalQuarryRock.exposure(start.pieces, lifted: [])
        for row in 0..<level.height {
            for column in 0..<level.width {
                XCTAssertEqual(closed[row][column], row == 0, "(\(column), \(row)) at the start")
            }
        }
        XCTAssertEqual(start.failure, .buried(node: Self.nodeIndex(level, wall)))
        let right = Cell(column: 4, row: 0)
        let liftedRight: CrystalQuarryReport = judged(level, Plan(splits: [], lifts: [right]))
        XCTAssertEqual(liftedRight.failure, .buried(node: Self.nodeIndex(level, wall)), "the west wall never opens")
        let open: [[Bool]] = CrystalQuarryRock.exposure(liftedRight.pieces, lifted: [right])
        let ref: ReferenceReport = QuarryReference.report(level, Plan(splits: [], lifts: [right]))
        XCTAssertEqual(open, ref.exposure)
        for column in 0..<level.width { XCTAssertFalse(open[level.height - 1][column], "bed row at column \(column)") }
        for row in 1..<level.height { XCTAssertFalse(open[row][0], "west wall column at row \(row)") }
        XCTAssertTrue(open[3][4], "(4, 3) lies under the lifted block")
        XCTAssertTrue(open[1][3], "(3, 1) lies beside the lifted block")
        let won: CrystalQuarryReport = judged(level, Self.winning)
        XCTAssertTrue(won.wins, "lifting the block above opens (0, 2) from the north")
    }
}

extension ReferenceRock {
    /// The piece-name grid after `splits` in order.
    static func pieces(_ level: CrystalQuarryLevel, _ splits: [CrystalQuarrySplit]) -> [[CrystalQuarryCell]] {
        var rock = ReferenceRock(level)
        for split in splits { rock.divide(split.piece, split.plane) }
        return rock.nameGrid()
    }
}
