// CrystalQuarryFixtures — feature 531 (R02-G24-01) T-R02G2401-002 (SC-R02G2401-001 … 004). Seeded Crystal Quarry
// levels with known winning plans. A fixture draws a lattice of 5 … 10 by 5 … 9 cells, 4 … 8 seeds at distinct cells
// (a draw with a disconnected chunk is skipped), 0 … 2 bedrock seeds among those whose chunk reaches the bed, and 3 … 8
// distinct cleavage planes; it plans 1 … 3 splits of non-bedrock pieces (each a distinct (piece name, plane) with both
// sides non-empty) and 1 … 2 lifts of non-bedrock pieces after the splits, kept only when every remaining piece stays
// supported. Targets (1 … 3) are taken from cells the plan exposes below row 0 (so the start, which exposes only row 0,
// does not win); other nodes are drawn, critical only outside the lifted pieces; seams join nodes within Chebyshev
// distance 1 … 3, critical only when no planned split crosses them. The energy is at least the plan's cost (cost +
// 0 … 3) and the budget at least its actions (actions + 0 … 2). The real level is built with the "targets exposed"
// rule and the winning plan is re-judged; a draw that fails is skipped within a bounded loop, so the generator stays
// deterministic. Explicit types, plain loops.
import Foundation
import VisualCoreSimulation
@testable import CrystalQuarryCore

/// A seeded level with its known winning plan.
struct CrystalQuarryFixture: Sendable {
    /// The level.
    let level: CrystalQuarryLevel
    /// The winning plan: splits naming their piece by its name when planned, lifts naming pieces after the splits.
    let winning: CrystalQuarryPlan

    /// The fixture seed of the feature.
    static let seed: UInt64 = 2_531

    /// The number of planning actions that reach the winning plan: one per split, one per lift.
    var winningActions: Int { winning.splits.count + winning.lifts.count }

    /// The play actions that reach the winning plan from a new play and commit it (feature 531 T-R02G2401-004): for
    /// each split in plan order a `select` of its plane when that plane is not selected (a play starts with
    /// `level.planes[0]`) and the split of its piece, then the lifts in name order, then `commit`.
    var actions: [CrystalQuarryAction] {
        var actions: [CrystalQuarryAction] = []
        var selected: CrystalQuarryPlane = level.planes[0]
        for split in winning.splits {
            if split.plane != selected {
                actions.append(.select(split.plane))
                selected = split.plane
            }
            actions.append(.split(split.piece))
        }
        for lift in winning.lifts { actions.append(.lift(lift)) }
        actions.append(.commit)
        return actions
    }

    /// The energy the winning plan spends.
    var winningCost: Int { CrystalQuarryRock.report(level, plan: winning).energySpent }

    /// `count` fixtures from `seed`, in order (fewer only if the bounded number of draws runs out).
    static func all(count: Int, seed: UInt64 = seed) -> [CrystalQuarryFixture] {
        var random = SeededRandom(seed: seed)
        var fixtures: [CrystalQuarryFixture] = []
        var draws = 0
        while fixtures.count < count && draws < count * 40 {
            draws += 1
            if let fixture = make(&random, index: fixtures.count) { fixtures.append(fixture) }
        }
        return fixtures
    }

    /// One fixture, or nil when the draw does not qualify.
    static func make(_ random: inout SeededRandom, index: Int) -> CrystalQuarryFixture? {
        typealias Cell = CrystalQuarryCell
        let width: Int = random.int(5...10)
        let height: Int = random.int(5...9)

        // Seeds, chunks and bedrock.
        var seeds: [Cell] = []
        let seedCount: Int = random.int(4...8)
        var seedTries = 0
        while seeds.count < seedCount && seedTries < 64 {
            seedTries += 1
            let cell = Cell(column: random.int(0...(width - 1)), row: random.int(0...(height - 1)))
            if !seeds.contains(cell) { seeds.append(cell) }
        }
        guard seeds.count == seedCount else { return nil }
        let chunks: [[Int]] = CrystalQuarryRock.chunks(width: width, height: height, seeds: seeds)
        for chunk in 0..<seeds.count where !CrystalQuarryLevel.isConnected(chunks, chunk: chunk) { return nil }
        var onBed: [Int] = []
        for chunk in 0..<seeds.count where chunks[height - 1].contains(chunk) { onBed.append(chunk) }
        var bedrock: [Int] = []
        let bedrockCount: Int = random.int(0...min(2, onBed.count))
        var bedrockTries = 0
        while bedrock.count < bedrockCount && bedrockTries < 32 {
            bedrockTries += 1
            let pick: Int = onBed[random.int(0...(onBed.count - 1))]
            if !bedrock.contains(pick) { bedrock.append(pick) }
        }
        func isBedrock(_ cell: Cell) -> Bool { bedrock.contains(chunks[cell.row][cell.column]) }

        // Planes.
        var planes: [CrystalQuarryPlane] = []
        let planeCount: Int = random.int(3...8)
        var planeTries = 0
        while planes.count < planeCount && planeTries < 64 {
            planeTries += 1
            let direction: CrystalQuarryCleavage = CrystalQuarryCleavage(rawValue: random.int(0...3)) ?? .horizontal
            let offsets: ClosedRange<Int> = direction.offsets(width: width, height: height)
            let plane = CrystalQuarryPlane(direction: direction, offset: random.int(offsets))
            if !planes.contains(plane) { planes.append(plane) }
        }
        guard planes.count >= 2 else { return nil }

        // The winning splits.
        var pieces: [[Cell]] = CrystalQuarryRock.startPieces(chunks)
        var splits: [CrystalQuarrySplit] = []
        let splitCount: Int = random.int(1...3)
        var splitTries = 0
        while splits.count < splitCount && splitTries < 48 {
            splitTries += 1
            let cell = Cell(column: random.int(0...(width - 1)), row: random.int(0...(height - 1)))
            if isBedrock(cell) { continue }
            let plane: CrystalQuarryPlane = planes[random.int(0...(planes.count - 1))]
            let name: Cell = pieces[cell.row][cell.column]
            let split = CrystalQuarrySplit(piece: name, plane: plane)
            if splits.contains(split) { continue }
            let parts = CrystalQuarryRock.sides(plane, piece: name, pieces: pieces)
            if parts.low.isEmpty || parts.high.isEmpty { continue }
            CrystalQuarryRock.divide(plane, piece: name, pieces: &pieces)
            splits.append(split)
        }
        guard !splits.isEmpty else { return nil }

        // The winning lifts.
        var liftable: [Cell] = []
        for row in 0..<height {
            for column in 0..<width {
                let name: Cell = pieces[row][column]
                if !isBedrock(name) && !liftable.contains(name) { liftable.append(name) }
            }
        }
        guard !liftable.isEmpty else { return nil }
        var lifts: [Cell] = []
        let liftCount: Int = random.int(1...min(2, liftable.count))
        var liftTries = 0
        while lifts.count < liftCount && liftTries < 32 {
            liftTries += 1
            let pick: Cell = liftable[random.int(0...(liftable.count - 1))]
            if !lifts.contains(pick) { lifts.append(pick) }
        }
        let liftedSet: Set<Cell> = Set(lifts)
        func isLifted(_ cell: Cell) -> Bool { liftedSet.contains(pieces[cell.row][cell.column]) }
        let winning = CrystalQuarryPlan(splits: splits, lifts: lifts)

        // Targets: cells the plan exposes below row 0, outside the lifted pieces and the bedrock.
        let open: [[Bool]] = CrystalQuarryRock.exposure(pieces, lifted: liftedSet)
        var candidates: [Cell] = []
        for row in 1..<height {
            for column in 0..<width {
                let cell = Cell(column: column, row: row)
                if open[row][column] && !isLifted(cell) && !isBedrock(cell) { candidates.append(cell) }
            }
        }
        guard !candidates.isEmpty else { return nil }
        var nodes: [CrystalQuarryNode] = []
        var taken: Set<Cell> = []
        let targetCount: Int = random.int(1...min(3, candidates.count))
        var targetTries = 0
        while nodes.count < targetCount && targetTries < 32 {
            targetTries += 1
            let pick: Cell = candidates[random.int(0...(candidates.count - 1))]
            if taken.contains(pick) { continue }
            taken.insert(pick)
            nodes.append(CrystalQuarryNode(cell: pick, kind: .target))
        }
        // A plain partner beside the first target, so a seam always exists.
        let first: Cell = nodes[0].cell
        for direction in CrystalQuarryDirection.allCases {
            let next: Cell = first.moved(direction)
            let inside: Bool = next.column >= 0 && next.column < width && next.row >= 0 && next.row < height
            if inside && !taken.contains(next) && !isBedrock(next) {
                taken.insert(next)
                nodes.append(CrystalQuarryNode(cell: next, kind: .plain))
                break
            }
        }
        let extraCount: Int = random.int(1...4)
        var extraTries = 0
        var extras = 0
        while extras < extraCount && extraTries < 32 {
            extraTries += 1
            let cell = Cell(column: random.int(0...(width - 1)), row: random.int(0...(height - 1)))
            if taken.contains(cell) || isBedrock(cell) { continue }
            taken.insert(cell)
            extras += 1
            let critical: Bool = !isLifted(cell) && random.int(0...2) == 0
            nodes.append(CrystalQuarryNode(cell: cell, kind: critical ? .critical : .plain))
        }
        guard CrystalQuarryLevel.nodeCounts.contains(nodes.count) else { return nil }

        // Seams within reach, all plain on the probe.
        var seams: [CrystalQuarrySeam] = []
        var firstEligible: CrystalQuarrySeam?
        for a in 0..<nodes.count {
            for b in (a + 1)..<max(a + 1, nodes.count) {
                let p: Cell = nodes[a].cell
                let q: Cell = nodes[b].cell
                let reach: Int = max(abs(p.column - q.column), abs(p.row - q.row))
                guard CrystalQuarryLevel.seamReach.contains(reach) else { continue }
                let seam = CrystalQuarrySeam(a: a, b: b, critical: false)
                if firstEligible == nil { firstEligible = seam }
                if seams.count < 24 && random.int(0...1) == 0 { seams.append(seam) }
            }
        }
        if seams.isEmpty, let seam = firstEligible { seams.append(seam) }
        guard !seams.isEmpty else { return nil }
        guard let probe = try? CrystalQuarryLevel(
            id: "probe", seed: 0, difficulty: 1, width: width, height: height, seeds: seeds, bedrock: bedrock,
            nodes: nodes, seams: seams, planes: planes, energy: 99, budget: 24, tutorial: false,
            refusingExposed: false) else { return nil }
        let probeReport: CrystalQuarryReport = CrystalQuarryRock.report(probe, plan: winning)
        guard probeReport.wins, probeReport.energySpent <= 99 else { return nil }
        var crossed: Set<Int> = []
        for step in probeReport.steps {
            for seam in step.crossedSeams { crossed.insert(seam) }
        }

        // Critical seams among those the plan keeps; energy and budget from the plan.
        var finalSeams: [CrystalQuarrySeam] = []
        for index in 0..<probe.seams.count {
            let seam: CrystalQuarrySeam = probe.seams[index]
            let critical: Bool = !crossed.contains(index) && random.int(0...2) == 0
            finalSeams.append(CrystalQuarrySeam(a: seam.a, b: seam.b, critical: critical))
        }
        let energy: Int = max(1, min(99, probeReport.energySpent + random.int(0...3)))
        let actions: Int = winning.splits.count + winning.lifts.count
        let budget: Int = min(24, actions + random.int(0...2))
        guard let level = try? CrystalQuarryLevel(
            id: "fixture-\(index)", seed: UInt64(index), difficulty: 1 + index % 5, width: width, height: height,
            seeds: seeds, bedrock: bedrock, nodes: probe.nodes, seams: finalSeams, planes: planes, energy: energy,
            budget: budget, tutorial: index % 4 == 0) else { return nil }
        guard CrystalQuarryRock.report(level, plan: winning).wins else { return nil }
        return CrystalQuarryFixture(level: level, winning: winning)
    }
}
