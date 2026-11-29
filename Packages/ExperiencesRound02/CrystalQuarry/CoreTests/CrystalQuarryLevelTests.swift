// CrystalQuarryLevelTests — feature 531 (R02-G24-01) T-R02G2401-002 (FR-R02G2401-001 … 005, 009, 011, 013, 014;
// SC-R02G2401-001, 003, 004, 005). Ranges, every level refusal, the stored form, chunk ties, each plane direction's
// side rule, cut costs, piece names, exposure, support, hand cases of the commit judge (energy one unit either side,
// a cut either side of a critical seam, a lift either side of collapse, carried gems, buried targets), the fixtures
// and the words. Explicit types, plain loops.
//
// The hand level is 6 × 4 with seeds (1, 0), (4, 0), (1, 3), (4, 3), so its chunks are the four 3 × 2 quadrants named
// (0, 0), (3, 0), (0, 2) and (3, 2); the bottom-right chunk (seed 4) is bedrock. Nodes: (1, 0) plain, (1, 1) target,
// (2, 1) plain, (4, 1) critical; seams (1, 0)–(1, 1), critical (1, 1)–(2, 1), (2, 1)–(4, 1). Planes: horizontal 1,
// vertical 1, 2 and 4, rising 2, falling 1. Its known winning plan splits (0, 0) by horizontal 1 (cost 3) and lifts
// the top strip (0, 0).
import Foundation
import XCTest
@testable import CrystalQuarryCore

final class CrystalQuarryLevelTests: XCTestCase {
    typealias Cell = CrystalQuarryCell
    typealias Level = CrystalQuarryLevel
    typealias Plane = CrystalQuarryPlane
    typealias Node = CrystalQuarryNode
    typealias Seam = CrystalQuarrySeam
    typealias Split = CrystalQuarrySplit
    typealias Plan = CrystalQuarryPlan

    static let seeds: [Cell] = [Cell(column: 1, row: 0), Cell(column: 4, row: 0), Cell(column: 1, row: 3),
                                Cell(column: 4, row: 3)]
    static let nodes: [Node] = [Node(cell: Cell(column: 1, row: 0), kind: .plain),
                                Node(cell: Cell(column: 1, row: 1), kind: .target),
                                Node(cell: Cell(column: 2, row: 1), kind: .plain),
                                Node(cell: Cell(column: 4, row: 1), kind: .critical)]
    static let seams: [Seam] = [Seam(a: 0, b: 1, critical: false), Seam(a: 1, b: 2, critical: true),
                                Seam(a: 2, b: 3, critical: false)]
    static let h1 = Plane(direction: .horizontal, offset: 1)
    static let v1 = Plane(direction: .vertical, offset: 1)
    static let v2 = Plane(direction: .vertical, offset: 2)
    static let v4 = Plane(direction: .vertical, offset: 4)
    static let r2 = Plane(direction: .rising, offset: 2)
    static let f1 = Plane(direction: .falling, offset: 1)
    static let planes: [Plane] = [h1, v1, v2, v4, r2, f1]

    /// The hand level with `energy` and `budget`.
    static func hand(energy: Int = 3, budget: Int = 4) throws -> Level {
        try Level(id: "hand", seed: 1, difficulty: 1, width: 6, height: 4, seeds: seeds, bedrock: [3], nodes: nodes,
                  seams: seams, planes: planes, energy: energy, budget: budget, tutorial: false)
    }

    /// The hand level's known winning plan.
    static let winning = Plan(splits: [Split(piece: Cell(column: 0, row: 0), plane: h1)],
                              lifts: [Cell(column: 0, row: 0)])

    static func c(_ column: Int, _ row: Int) -> Cell { Cell(column: column, row: row) }

    // MARK: Ranges, directions and cells

    func testRanges() {
        XCTAssertEqual(Level.schema, 1)
        XCTAssertEqual(Level.difficulties, 1...5)
        XCTAssertEqual(Level.widths, 4...12)
        XCTAssertEqual(Level.heights, 4...10)
        XCTAssertEqual(Level.seedCounts, 3...12)
        XCTAssertEqual(Level.bedrockCounts, 0...3)
        XCTAssertEqual(Level.planeCounts, 2...16)
        XCTAssertEqual(Level.nodeCounts, 2...16)
        XCTAssertEqual(Level.targetCounts, 1...8)
        XCTAssertEqual(Level.seamCounts, 1...24)
        XCTAssertEqual(Level.seamReach, 1...3)
        XCTAssertEqual(Level.energies, 1...99)
        XCTAssertEqual(Level.budgets, 1...24)
    }

    func testDirectionsCellsAndPlaneOrder() {
        var columns: [Int] = []
        var rows: [Int] = []
        for d in CrystalQuarryDirection.allCases {
            columns.append(d.offset.column)
            rows.append(d.offset.row)
        }
        XCTAssertEqual(columns, [0, 1, 0, -1])
        XCTAssertEqual(rows, [-1, 0, 1, 0])
        XCTAssertEqual(Self.c(2, 2).moved(.west), Self.c(1, 2))
        XCTAssertEqual(Self.c(2, 2).moved(.north), Self.c(2, 1))
        XCTAssertTrue(Self.c(5, 0) < Self.c(0, 1))
        XCTAssertFalse(Self.c(0, 1) < Self.c(5, 0))
        let unordered: [Plane] = [Self.f1, Self.h1, Self.v4, Self.r2, Self.v1]
        XCTAssertEqual(unordered.sorted(), [Self.h1, Self.v1, Self.v4, Self.r2, Self.f1])
        XCTAssertEqual(CrystalQuarryCleavage.horizontal.next, .vertical)
        XCTAssertEqual(CrystalQuarryCleavage.vertical.next, .rising)
        XCTAssertEqual(CrystalQuarryCleavage.rising.next, .falling)
        XCTAssertEqual(CrystalQuarryCleavage.falling.next, .horizontal)
        let plan = Plan(splits: [], lifts: [Self.c(3, 0), Self.c(0, 2), Self.c(3, 0), Self.c(0, 0)])
        XCTAssertEqual(plan.lifts, [Self.c(0, 0), Self.c(3, 0), Self.c(0, 2)], "lifts ascending and distinct")
        XCTAssertTrue(Node(cell: Self.c(0, 0), kind: .target).isCritical)
        XCTAssertTrue(Node(cell: Self.c(0, 0), kind: .critical).isCritical)
        XCTAssertFalse(Node(cell: Self.c(0, 0), kind: .plain).isCritical)
    }

    // MARK: Planes

    func testEachPlaneDirectionsSideRule() {
        let h2 = Plane(direction: .horizontal, offset: 2)
        XCTAssertTrue(h2.isLow(Self.c(5, 1)), "horizontal: r < k")
        XCTAssertFalse(h2.isLow(Self.c(0, 2)))
        let v3 = Plane(direction: .vertical, offset: 3)
        XCTAssertTrue(v3.isLow(Self.c(2, 3)), "vertical: c < k")
        XCTAssertFalse(v3.isLow(Self.c(3, 0)))
        let r4 = Plane(direction: .rising, offset: 4)
        XCTAssertTrue(r4.isLow(Self.c(3, 0)), "rising: c + r < k")
        XCTAssertTrue(r4.isLow(Self.c(0, 3)))
        XCTAssertFalse(r4.isLow(Self.c(2, 2)))
        XCTAssertTrue(Self.f1.isLow(Self.c(0, 0)), "falling: c − r < k")
        XCTAssertTrue(Self.f1.isLow(Self.c(3, 3)))
        XCTAssertFalse(Self.f1.isLow(Self.c(1, 0)))
        XCTAssertFalse(Self.f1.isLow(Self.c(2, 1)))
        let fNeg = Plane(direction: .falling, offset: -1)
        XCTAssertFalse(fNeg.isLow(Self.c(0, 1)), "c − r = −1 is not below −1")
        XCTAssertTrue(fNeg.isLow(Self.c(0, 2)))
        XCTAssertEqual(CrystalQuarryCleavage.horizontal.offsets(width: 6, height: 4), 1...3)
        XCTAssertEqual(CrystalQuarryCleavage.vertical.offsets(width: 6, height: 4), 1...5)
        XCTAssertEqual(CrystalQuarryCleavage.rising.offsets(width: 6, height: 4), 1...8)
        XCTAssertEqual(CrystalQuarryCleavage.falling.offsets(width: 6, height: 4), -2...5)
        // Every offset in range puts at least one lattice cell on each side, and no cell lies on a plane.
        for width in [4, 7, 12] {
            for height in [4, 9, 10] {
                for direction in CrystalQuarryCleavage.allCases {
                    for offset in direction.offsets(width: width, height: height) {
                        let plane = Plane(direction: direction, offset: offset)
                        var low = 0
                        var high = 0
                        for row in 0..<height {
                            for column in 0..<width {
                                if plane.isLow(Self.c(column, row)) { low += 1 } else { high += 1 }
                            }
                        }
                        XCTAssertGreaterThan(low, 0)
                        XCTAssertGreaterThan(high, 0)
                        XCTAssertEqual(low + high, width * height)
                    }
                }
            }
        }
    }

    // MARK: Chunks, pieces, sides and costs

    func testChunksAndTies() throws {
        let level = try Self.hand()
        let chunks: [[Int]] = CrystalQuarryRock.chunks(level)
        XCTAssertEqual(chunks, [[0, 0, 0, 1, 1, 1], [0, 0, 0, 1, 1, 1], [2, 2, 2, 3, 3, 3], [2, 2, 2, 3, 3, 3]])
        let tie: [[Int]] = CrystalQuarryRock.chunks(width: 4, height: 2, seeds: [Self.c(0, 0), Self.c(2, 0)])
        XCTAssertEqual(tie, [[0, 0, 1, 1], [0, 0, 1, 1]], "column 1 is equally near both seeds: the lower index wins")
        let swapped: [[Int]] = CrystalQuarryRock.chunks(width: 4, height: 2, seeds: [Self.c(2, 0), Self.c(0, 0)])
        XCTAssertEqual(swapped, [[1, 0, 0, 0], [1, 0, 0, 0]], "the tie follows the seed index, not the position")
        XCTAssertEqual(level.startReport.pieceNames, [Self.c(0, 0), Self.c(3, 0), Self.c(0, 2), Self.c(3, 2)])
    }

    func testPieceNamesSidesAndCutCosts() throws {
        let level = try Self.hand()
        let start: [[Cell]] = CrystalQuarryRock.pieces(level, splits: [])
        XCTAssertEqual(start[1][2], Self.c(0, 0))
        XCTAssertEqual(start[3][5], Self.c(3, 2))
        let tl = Self.c(0, 0)
        XCTAssertEqual(CrystalQuarryRock.cost(Self.h1, piece: tl, pieces: start), 3)
        XCTAssertEqual(CrystalQuarryRock.cost(Self.v1, piece: tl, pieces: start), 2)
        XCTAssertEqual(CrystalQuarryRock.cost(Self.v2, piece: tl, pieces: start), 2)
        XCTAssertEqual(CrystalQuarryRock.cost(Self.r2, piece: tl, pieces: start), 3)
        XCTAssertEqual(CrystalQuarryRock.cost(Self.f1, piece: tl, pieces: start), 3)
        XCTAssertEqual(CrystalQuarryRock.cost(Self.v4, piece: tl, pieces: start), 0, "the plane misses the piece")
        XCTAssertEqual(CrystalQuarryRock.cost(Self.f1, piece: Self.c(2, 1), pieces: start), 3,
                       "any cell of the piece names it")
        XCTAssertEqual(CrystalQuarryRock.cost(Self.h1, piece: Self.c(9, 9), pieces: start), 0)
        let rising = CrystalQuarryRock.sides(Self.r2, piece: tl, pieces: start)
        XCTAssertEqual(rising.low, [Self.c(0, 0), Self.c(1, 0), Self.c(0, 1)])
        XCTAssertEqual(rising.high, [Self.c(2, 0), Self.c(1, 1), Self.c(2, 1)])
        let falling = CrystalQuarryRock.sides(Self.f1, piece: tl, pieces: start)
        XCTAssertEqual(falling.low, [Self.c(0, 0), Self.c(0, 1), Self.c(1, 1)])
        XCTAssertEqual(falling.high, [Self.c(1, 0), Self.c(2, 0), Self.c(2, 1)])
        XCTAssertTrue(CrystalQuarryRock.sides(Self.v4, piece: tl, pieces: start).high.isEmpty)

        let twice: [[Cell]] = CrystalQuarryRock.pieces(level, splits: [Split(piece: tl, plane: Self.h1),
                                                                       Split(piece: Self.c(1, 1), plane: Self.v2)])
        XCTAssertEqual(twice[0], [tl, tl, tl, Self.c(3, 0), Self.c(3, 0), Self.c(3, 0)])
        XCTAssertEqual(twice[1], [Self.c(0, 1), Self.c(0, 1), Self.c(2, 1), Self.c(3, 0), Self.c(3, 0), Self.c(3, 0)],
                       "each side is named by its first cell in (row, column) order")
        let ignored: [[Cell]] = CrystalQuarryRock.pieces(level, splits: [Split(piece: Self.c(9, 9), plane: Self.h1),
                                                                         Split(piece: tl, plane: Self.v4)])
        XCTAssertEqual(ignored, start, "a split off the lattice or with an empty side divides nothing")
        let again: [[Cell]] = CrystalQuarryRock.pieces(level, splits: [Split(piece: tl, plane: Self.h1),
                                                                       Split(piece: tl, plane: Self.h1)])
        XCTAssertEqual(again, CrystalQuarryRock.pieces(level, splits: [Split(piece: tl, plane: Self.h1)]))
    }

    // MARK: Exposure and support

    func testExposureOpensOnlyAtTheFaceAndBesideLiftedPieces() throws {
        let level = try Self.hand()
        let start: [[Cell]] = CrystalQuarryRock.pieces(level, splits: [])
        let closed: [[Bool]] = CrystalQuarryRock.exposure(start, lifted: [])
        XCTAssertEqual(closed[0], [true, true, true, true, true, true], "row 0 lies under the open face")
        for row in 1..<4 {
            XCTAssertEqual(closed[row], [false, false, false, false, false, false], "the sides and the bed are walls")
        }
        let open: [[Bool]] = CrystalQuarryRock.exposure(start, lifted: [Self.c(0, 2)])
        XCTAssertEqual(open[1], [true, true, true, false, false, false], "north of the lifted piece")
        XCTAssertEqual(open[2][3], true, "east of the lifted piece")
        XCTAssertEqual(open[3][3], true, "east of the lifted piece on the bed row")
        XCTAssertEqual(open[3][4], false)
        XCTAssertEqual(open[2][5], false, "the side wall never opens")
        let report = CrystalQuarryRock.report(level, plan: Plan(splits: [], lifts: [Self.c(0, 2)]))
        XCTAssertEqual(report.exposedNodes, [0, 1, 2], "(1, 1) is exposed from below; (4, 1) stays buried")
        XCTAssertEqual(report.exposedSeams, [0, 1])
        XCTAssertNil(report.failure, "exposure from below wins")
    }

    func testSupportAndTheSupportGraph() throws {
        let level = try Self.hand()
        let start = level.startReport
        XCTAssertEqual(start.supported, start.pieceNames, "with an empty plan every piece is supported")
        XCTAssertEqual(start.supportGraph, [[Self.c(0, 0), Self.c(3, 0)], [Self.c(0, 0), Self.c(0, 2)],
                                            [Self.c(3, 0), Self.c(3, 2)], [Self.c(0, 2), Self.c(3, 2)]])
        let collapse = Plan(splits: [Split(piece: Self.c(3, 0), plane: Self.v4)],
                            lifts: [Self.c(3, 0), Self.c(0, 2)])
        let report = CrystalQuarryRock.report(level, plan: collapse)
        XCTAssertEqual(report.pieceNames, [Self.c(0, 0), Self.c(3, 0), Self.c(4, 0), Self.c(0, 2), Self.c(3, 2)])
        XCTAssertEqual(report.lifted, [Self.c(3, 0), Self.c(0, 2)])
        XCTAssertEqual(report.supported, [Self.c(4, 0), Self.c(3, 2)])
        XCTAssertEqual(report.supportGraph, [[Self.c(4, 0), Self.c(3, 2)]])
        XCTAssertEqual(report.failure, .collapse(piece: Self.c(0, 0)))
    }

    // MARK: The commit judge (hand cases)

    func testTheKnownPlanWinsAndTheReportIsExact() throws {
        let level = try Self.hand()
        XCTAssertEqual(level.startReport.failure, .buried(node: 1))
        let report = CrystalQuarryRock.report(level, plan: Self.winning)
        XCTAssertTrue(report.wins)
        XCTAssertEqual(report.steps, [CrystalQuarryStep(index: 0, split: Self.winning.splits[0], cost: 3,
                                                        energyBefore: 3, crossedSeams: [0])])
        XCTAssertEqual(report.energySpent, 3)
        XCTAssertEqual(report.energyLeft, 0, "a cost equal to the energy left is allowed")
        XCTAssertEqual(report.pieceNames, [Self.c(0, 0), Self.c(3, 0), Self.c(0, 1), Self.c(0, 2), Self.c(3, 2)])
        XCTAssertEqual(report.lifted, [Self.c(0, 0)])
        XCTAssertEqual(report.supported, [Self.c(3, 0), Self.c(0, 1), Self.c(0, 2), Self.c(3, 2)])
        XCTAssertEqual(report.supportGraph, [[Self.c(3, 0), Self.c(0, 1)], [Self.c(3, 0), Self.c(3, 2)],
                                             [Self.c(0, 1), Self.c(0, 2)], [Self.c(0, 2), Self.c(3, 2)]])
        XCTAssertEqual(report.exposedNodes, [1, 2], "the node in the lifted piece is removed")
        XCTAssertEqual(report.exposedSeams, [1])
        XCTAssertEqual(report.chunks, CrystalQuarryRock.chunks(level))
        XCTAssertEqual(report, CrystalQuarryRock.report(level, plan: Self.winning), "deterministic")
    }

    func testEnergyOneUnitEitherSide() throws {
        let short = CrystalQuarryRock.report(try Self.hand(energy: 2), plan: Self.winning)
        XCTAssertEqual(short.failure, .energy(step: 0, plane: Self.h1, piece: Self.c(0, 0), cost: 3, energyLeft: 2))
        XCTAssertEqual(short.energyLeft, -1, "the report still applies the whole plan")
        XCTAssertTrue(CrystalQuarryRock.report(try Self.hand(energy: 3), plan: Self.winning).wins)
        XCTAssertTrue(CrystalQuarryRock.report(try Self.hand(energy: 4), plan: Self.winning).wins)
        let second = Plan(splits: [Split(piece: Self.c(3, 0), plane: Self.v4), Self.winning.splits[0]],
                          lifts: [Self.c(0, 0)])
        let report = CrystalQuarryRock.report(try Self.hand(energy: 4), plan: second)
        XCTAssertEqual(report.failure, .energy(step: 1, plane: Self.h1, piece: Self.c(0, 0), cost: 3, energyLeft: 2),
                       "the second split costs more than the energy left after the first")
        XCTAssertTrue(CrystalQuarryRock.report(try Self.hand(energy: 5), plan: second).wins)
    }

    func testACutEitherSideOfACriticalSeam() throws {
        let level = try Self.hand()
        let across = CrystalQuarryRock.report(level, plan: Plan(splits: [Split(piece: Self.c(0, 0), plane: Self.v2)],
                                                                lifts: []))
        XCTAssertEqual(across.steps[0].crossedSeams, [1])
        XCTAssertEqual(across.failure, .cleaved(step: 0, seam: 1))
        let beside = CrystalQuarryRock.report(level, plan: Plan(splits: [Split(piece: Self.c(0, 0), plane: Self.v1)],
                                                                lifts: []))
        XCTAssertEqual(beside.steps[0].crossedSeams, [])
        XCTAssertEqual(beside.failure, .buried(node: 1), "one column over the seam is intact")
        let poor = CrystalQuarryRock.report(try Self.hand(energy: 1),
                                            plan: Plan(splits: [Split(piece: Self.c(0, 0), plane: Self.v2)],
                                                       lifts: []))
        XCTAssertEqual(poor.failure?.code, "energy", "energy is judged before the seam on the same split")
    }

    func testLiftsCarryingCriticalGemsAndLiftsEitherSideOfCollapse() throws {
        let level = try Self.hand()
        XCTAssertEqual(CrystalQuarryRock.report(level, plan: Plan(splits: [], lifts: [Self.c(3, 0)])).failure,
                       .carried(piece: Self.c(3, 0), node: 3))
        XCTAssertEqual(CrystalQuarryRock.report(level, plan: Plan(splits: [], lifts: [Self.c(0, 0)])).failure,
                       .carried(piece: Self.c(0, 0), node: 1), "a target is critical")
        XCTAssertEqual(CrystalQuarryRock.report(level, plan: Plan(splits: [], lifts: [Self.c(0, 2), Self.c(3, 0)]))
                           .failure, .carried(piece: Self.c(3, 0), node: 3), "lifts are judged in name order")
        let split = [Split(piece: Self.c(3, 0), plane: Self.v4)]
        XCTAssertEqual(CrystalQuarryRock.report(level, plan: Plan(splits: split, lifts: [Self.c(3, 0), Self.c(0, 2)]))
                           .failure, .collapse(piece: Self.c(0, 0)))
        XCTAssertEqual(CrystalQuarryRock.report(level, plan: Plan(splits: split, lifts: [Self.c(3, 0)])).failure,
                       .buried(node: 1), "one lift fewer: the rock stands, the target stays buried")
        XCTAssertNil(CrystalQuarryRock.report(level, plan: Plan(splits: [], lifts: [Self.c(0, 2)])).failure)
        let both = Plan(splits: split, lifts: [Self.c(3, 0), Self.c(0, 2), Self.c(0, 0)])
        XCTAssertEqual(CrystalQuarryRock.report(level, plan: both).failure, .carried(piece: Self.c(0, 0), node: 1),
                       "a carried gem is judged before collapse")
    }

    // MARK: Refusals

    func testEveryLevelRefusal() {
        func refusal(id: String = "hand", difficulty: Int = 1, width: Int = 6, height: Int = 4,
                     seeds: [Cell] = CrystalQuarryLevelTests.seeds, bedrock: [Int] = [3],
                     nodes: [Node] = CrystalQuarryLevelTests.nodes, seams: [Seam] = CrystalQuarryLevelTests.seams,
                     planes: [Plane] = CrystalQuarryLevelTests.planes, energy: Int = 3, budget: Int = 4) -> String? {
            do {
                _ = try Level(id: id, seed: 1, difficulty: difficulty, width: width, height: height, seeds: seeds,
                              bedrock: bedrock, nodes: nodes, seams: seams, planes: planes, energy: energy,
                              budget: budget, tutorial: false)
                return nil
            } catch {
                if case let .level(name) = error { return name }
                return error.reasonCode
            }
        }
        XCTAssertNil(refusal())
        XCTAssertEqual(refusal(id: "Bad"), "id")
        XCTAssertEqual(refusal(id: ""), "id")
        XCTAssertEqual(refusal(difficulty: 0), "difficulty")
        XCTAssertEqual(refusal(difficulty: 6), "difficulty")
        XCTAssertEqual(refusal(width: 3), "width")
        XCTAssertEqual(refusal(width: 13), "width")
        XCTAssertEqual(refusal(height: 3), "height")
        XCTAssertEqual(refusal(height: 11), "height")
        XCTAssertEqual(refusal(energy: 0), "energy")
        XCTAssertEqual(refusal(energy: 100), "energy")
        XCTAssertEqual(refusal(budget: 0), "budget")
        XCTAssertEqual(refusal(budget: 25), "budget")
        XCTAssertEqual(refusal(seeds: [Self.c(1, 0), Self.c(4, 0)], bedrock: []), "seed count")
        var thirteen: [Cell] = []
        for i in 0..<13 { thirteen.append(Self.c(i % 6, i / 6)) }
        XCTAssertEqual(refusal(seeds: thirteen), "seed count")
        XCTAssertEqual(refusal(seeds: [Self.c(1, 0), Self.c(4, 0), Self.c(1, 3), Self.c(6, 3)]), "seed")
        XCTAssertEqual(refusal(seeds: [Self.c(1, 0), Self.c(4, 0), Self.c(1, 3), Self.c(1, 3)]), "seed")
        XCTAssertEqual(refusal(bedrock: [0, 1, 2, 3]), "bedrock count")
        XCTAssertEqual(refusal(bedrock: [4]), "bedrock")
        XCTAssertEqual(refusal(bedrock: [3, 3]), "bedrock")
        XCTAssertEqual(refusal(planes: [Self.h1]), "plane count")
        var seventeen: [Plane] = [Self.h1]
        for k in 1...8 { seventeen.append(Plane(direction: .rising, offset: k)) }
        for k in -2...5 { seventeen.append(Plane(direction: .falling, offset: k)) }
        XCTAssertEqual(refusal(planes: seventeen), "plane count")
        XCTAssertEqual(refusal(planes: [Self.h1, Plane(direction: .horizontal, offset: 4)]), "plane")
        XCTAssertEqual(refusal(planes: [Self.h1, Plane(direction: .vertical, offset: 0)]), "plane")
        XCTAssertEqual(refusal(planes: [Self.h1, Plane(direction: .falling, offset: -3)]), "plane")
        XCTAssertEqual(refusal(planes: [Self.h1, Plane(direction: .rising, offset: 9)]), "plane")
        XCTAssertEqual(refusal(planes: [Self.h1, Self.h1]), "plane")
        XCTAssertEqual(refusal(nodes: [Node(cell: Self.c(1, 1), kind: .target)]), "node count")
        var many: [Node] = []
        for i in 0..<17 { many.append(Node(cell: Self.c(i % 6, i / 6), kind: .target)) }
        XCTAssertEqual(refusal(nodes: many), "node count")
        var offLattice: [Node] = Self.nodes
        offLattice[0] = Node(cell: Self.c(1, 4), kind: .plain)
        XCTAssertEqual(refusal(nodes: offLattice), "node")
        var twice: [Node] = Self.nodes
        twice[2] = Node(cell: Self.c(1, 1), kind: .plain)
        XCTAssertEqual(refusal(nodes: twice), "node")
        var noTarget: [Node] = Self.nodes
        noTarget[1] = Node(cell: Self.c(1, 1), kind: .critical)
        XCTAssertEqual(refusal(nodes: noTarget), "target count")
        var nine: [Node] = []
        for i in 0..<9 { nine.append(Node(cell: Self.c(i % 3, i / 3), kind: .target)) }
        XCTAssertEqual(refusal(nodes: nine), "target count")
        XCTAssertEqual(refusal(seams: []), "seam count")
        XCTAssertEqual(refusal(seams: Array(repeating: Self.seams[0], count: 25)), "seam count")
        XCTAssertEqual(refusal(seams: [Seam(a: 0, b: 0, critical: false)]), "seam")
        XCTAssertEqual(refusal(seams: [Seam(a: 0, b: 4, critical: false)]), "seam")
        XCTAssertEqual(refusal(seams: [Seam(a: -1, b: 1, critical: false)]), "seam")
        var far: [Node] = Self.nodes
        far[3] = Node(cell: Self.c(5, 1), kind: .critical)
        XCTAssertNil(refusal(nodes: far), "(2, 1) to (5, 1) is within reach 3")
        XCTAssertEqual(refusal(nodes: far, seams: [Self.seams[0], Seam(a: 0, b: 3, critical: false)]), "seam reach")
        XCTAssertEqual(refusal(seams: [Self.seams[0], Seam(a: 1, b: 0, critical: true)]), "seam repeated")
        let small: [Node] = [Node(cell: Self.c(1, 1), kind: .target), Node(cell: Self.c(2, 2), kind: .plain)]
        let smallSeam: [Seam] = [Seam(a: 0, b: 1, critical: false)]
        XCTAssertEqual(refusal(width: 4, height: 4, seeds: [Self.c(0, 0), Self.c(2, 1), Self.c(3, 3)], bedrock: [],
                               nodes: small, seams: smallSeam, planes: [Self.h1, Self.v1]),
                       "chunk connected", "seed 2's chunk leaves (0, 3) cut off")
        XCTAssertEqual(refusal(bedrock: [0]), "bedrock bed")
        XCTAssertEqual(refusal(width: 4, height: 4, seeds: [Self.c(0, 3), Self.c(1, 3), Self.c(3, 3)],
                               bedrock: [0, 1, 2], nodes: small, seams: smallSeam, planes: [Self.h1, Self.v1]),
                       "nothing liftable")
        XCTAssertEqual(refusal(planes: [Plane(direction: .horizontal, offset: 2), Plane(direction: .vertical,
                                                                                        offset: 3)]),
                       "no cleavage")
        XCTAssertEqual(refusal(nodes: Self.nodes + [Node(cell: Self.c(5, 3), kind: .plain)]), "node on bedrock")
        var exposed: [Node] = Self.nodes
        exposed[0] = Node(cell: Self.c(1, 0), kind: .target)
        exposed[1] = Node(cell: Self.c(1, 1), kind: .plain)
        XCTAssertEqual(refusal(nodes: exposed), "targets exposed")
    }

    func testCanonicalOrderRemapsSeams() throws {
        let shuffled: [Node] = [Self.nodes[3], Self.nodes[1], Self.nodes[0], Self.nodes[2]]
        // Indices into `shuffled`: (1, 0) is 2, (1, 1) is 1, (2, 1) is 3, (4, 1) is 0.
        let seams: [Seam] = [Seam(a: 3, b: 0, critical: false), Seam(a: 2, b: 1, critical: false),
                             Seam(a: 3, b: 1, critical: true)]
        let level = try Level(id: "hand", seed: 1, difficulty: 1, width: 6, height: 4, seeds: Self.seeds,
                              bedrock: [3], nodes: shuffled, seams: seams,
                              planes: [Self.f1, Self.r2, Self.v4, Self.v2, Self.v1, Self.h1], energy: 3, budget: 4,
                              tutorial: false)
        XCTAssertEqual(level, try Self.hand())
        XCTAssertEqual(level.fingerprint, try Self.hand().fingerprint)
    }

    // MARK: Stored form

    func testTheStoredFormRoundTripsAndRefusesDamage() throws {
        let fixtures = CrystalQuarryFixture.all(count: 20)
        XCTAssertEqual(fixtures.count, 20)
        for fixture in fixtures {
            let data = fixture.level.encoded()
            XCTAssertEqual(try Level.decode(data), fixture.level)
            XCTAssertEqual(try JSONDecoder().decode(Level.self, from: data), fixture.level)
        }
        let hand = try Self.hand()
        XCTAssertEqual(try Level.decode(hand.encoded()), hand)
        let level = fixtures[0].level
        let text = String(decoding: level.encoded(), as: UTF8.self)
        XCTAssertTrue(text.hasPrefix("{\"bedrock\":"), "sorted keys")
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: level.encoded()) as? [String: Any])
        let keys: [String] = json.keys.sorted()
        XCTAssertEqual(keys, ["bedrock", "budget", "difficulty", "energy", "fingerprint", "height", "id", "nodes",
                              "planes", "schema", "seams", "seed", "seeds", "tutorial", "width"])
        let original = json
        json["energy"] = (json["energy"] as? Int ?? 1) % 99 + 1
        let edited = try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
        XCTAssertEqual(Self.code { try Level.decode(edited) }, "r02-g24.malformed", "fingerprint mismatch")
        json["schema"] = 2
        let newer = try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
        XCTAssertEqual(Self.code { try Level.decode(newer) }, "r02-g24.newer-schema")
        json["schema"] = 1
        json["budget"] = 99
        let invalid = try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
        XCTAssertEqual(Self.code { try Level.decode(invalid) }, "r02-g24.level")
        XCTAssertEqual(Self.code { try Level.decode(Data("{".utf8)) }, "r02-g24.malformed")
        json["schema"] = 0
        let older = try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
        XCTAssertEqual(Self.code { try Level.decode(older) }, "r02-g24.malformed")
        var missing = original
        missing.removeValue(forKey: "planes")
        let lacking = try JSONSerialization.data(withJSONObject: missing, options: [.sortedKeys])
        XCTAssertEqual(Self.code { try Level.decode(lacking) }, "r02-g24.malformed")
        XCTAssertThrowsError(try JSONDecoder().decode(Level.self, from: edited))
        XCTAssertThrowsError(try JSONDecoder().decode(Level.self, from: newer))
        XCTAssertThrowsError(try JSONDecoder().decode(Level.self, from: invalid))
        do {
            _ = try Level.decode(newer)
            XCTFail("a newer schema decodes")
        } catch {
            XCTAssertEqual(error, .newerSchema(2))
        }
        let plan = fixtures[0].winning
        XCTAssertEqual(try JSONDecoder().decode(Plan.self, from: try JSONEncoder().encode(plan)), plan)
    }

    static func code(_ body: () throws -> CrystalQuarryLevel) -> String? {
        do { _ = try body(); return nil } catch let error as CrystalQuarryError { return error.reasonCode } catch {
            return "\(error)"
        }
    }

    // MARK: Fixtures and words

    func testFixturesWinWithTheirKnownPlanAndNotAtTheStart() {
        let fixtures = CrystalQuarryFixture.all(count: 500)
        XCTAssertEqual(fixtures.count, 500)
        for fixture in fixtures {
            let level = fixture.level
            let report = CrystalQuarryRock.report(level, plan: fixture.winning)
            XCTAssertTrue(report.wins)
            XCTAssertFalse(level.startReport.wins)
            XCTAssertEqual(level.startReport.failure?.code, "buried")
            XCTAssertLessThanOrEqual(fixture.winningActions, level.budget)
            XCTAssertLessThanOrEqual(report.energySpent, level.energy)
            XCTAssertEqual(report.energySpent + report.energyLeft, level.energy)
            XCTAssertEqual(report.supported.count, report.pieceNames.count - report.lifted.count)
            for lift in fixture.winning.lifts {
                XCTAssertTrue(report.pieceNames.contains(lift), "a lift names a piece after the splits")
                XCTAssertFalse(level.isBedrock(chunk: report.chunks[lift.row][lift.column]))
            }
            for split in fixture.winning.splits {
                XCTAssertTrue(level.planes.contains(split.plane))
            }
        }
        XCTAssertEqual(CrystalQuarryFixture.all(count: 5).map { $0.level.fingerprint },
                       CrystalQuarryFixture.all(count: 5).map { $0.level.fingerprint }, "deterministic")
    }

    func testWords() throws {
        let level = try Self.hand()
        let report = CrystalQuarryRock.report(level, plan: Self.winning)
        XCTAssertEqual(level.cellDescription(Self.c(1, 1), plan: Self.winning, report: report),
                       "(1, 1): chunk 1, piece (0, 1), target gem, seams to (1, 0) and critical (2, 1), exposed, "
                           + "supported")
        XCTAssertEqual(level.cellDescription(Self.c(1, 0), plan: Self.winning, report: report),
                       "(1, 0): chunk 1, piece (0, 0), gem, seam to (1, 1), lifted")
        XCTAssertEqual(level.cellDescription(Self.c(4, 3), plan: Self.winning, report: report),
                       "(4, 3): chunk 4, bedrock, piece (3, 2), buried, supported")
        XCTAssertEqual(level.cellDescription(Self.c(4, 1), plan: level.start, report: level.startReport),
                       "(4, 1): chunk 2, piece (3, 0), critical gem, seam to (2, 1), buried, supported")
        XCTAssertEqual(level.cellDescription(Self.c(6, 0), plan: level.start, report: level.startReport),
                       "(6, 0): off the lattice")
        XCTAssertEqual(level.stepDescription(report.steps[0]),
                       "split 1: horizontal plane 1 across piece (0, 0), cost 3 of 3 energy left")
        let step = CrystalQuarryStep(index: 1, split: Split(piece: Self.c(2, 1), plane: Plane(direction: .falling,
                                                                                              offset: 3)),
                                     cost: 4, energyBefore: 9, crossedSeams: [])
        XCTAssertEqual(level.stepDescription(step), "split 2: falling plane 3 across piece (2, 1), cost 4 of 9 energy left")
        XCTAssertEqual(level.failureDescription(.energy(step: 0, plane: Self.h1, piece: Self.c(0, 0), cost: 3,
                                                        energyLeft: 2)),
                       "split 1: horizontal plane 1 across piece (0, 0) costs 3, above the 2 energy left")
        XCTAssertEqual(level.failureDescription(.cleaved(step: 0, seam: 1)),
                       "split 1 crosses critical seam (1, 1) to (2, 1)")
        XCTAssertEqual(level.failureDescription(.carried(piece: Self.c(3, 0), node: 3)),
                       "lifting piece (3, 0) carries critical gem (4, 1) away")
        XCTAssertEqual(level.failureDescription(.collapse(piece: Self.c(0, 4))), "piece (0, 4) unsupported")
        XCTAssertEqual(level.failureDescription(.buried(node: 1)), "target (1, 1) buried")
        XCTAssertEqual(level.nodeDescription(1, report: report), "target (1, 1) exposed")
        XCTAssertEqual(level.nodeDescription(0, report: report), "gem (1, 0) lifted away")
        XCTAssertEqual(level.nodeDescription(3, report: report), "critical gem (4, 1) buried")
        XCTAssertEqual(level.seamDescription(0), "seam (1, 0) to (1, 1)")
        XCTAssertEqual(level.progressDescription(report: report, actionsLeft: 2),
                       "targets exposed 1 of 1; seams exposed 1 of 3; 4 pieces, all supported; energy 0 of 3 left; "
                           + "2 actions left")
        let collapse = CrystalQuarryRock.report(level, plan: Plan(splits: [Split(piece: Self.c(3, 0), plane: Self.v4)],
                                                                  lifts: [Self.c(3, 0), Self.c(0, 2)]))
        XCTAssertEqual(level.progressDescription(report: collapse, actionsLeft: 1),
                       "targets exposed 1 of 1; seams exposed 3 of 3; 3 pieces, 2 supported; energy 1 of 3 left; "
                           + "1 action left")
        let poor = try Self.hand(energy: 2)
        XCTAssertEqual(poor.progressDescription(report: CrystalQuarryRock.report(poor, plan: Self.winning),
                                                actionsLeft: 0),
                       "targets exposed 1 of 1; seams exposed 1 of 3; 4 pieces, all supported; energy −1 of 2 left; "
                           + "0 actions left")
        XCTAssertEqual(Plane(direction: .falling, offset: -1).words, "falling plane −1")
        XCTAssertEqual(Self.r2.words, "rising plane 2")
        XCTAssertEqual(Self.c(5, 3).words, "(5, 3)")
        XCTAssertEqual(CrystalQuarryDirection.west.words, "west")
        XCTAssertEqual(CrystalQuarryCleavage.vertical.words, "vertical")
        XCTAssertEqual(Node.Kind.target.words, "target gem")
        var codes: [String] = []
        let errors: [CrystalQuarryError] = [.level("x"), .action("x"), .budget, .stage, .stale, .newerSchema(2),
                                            .malformed("x")]
        for error in errors { codes.append(error.reasonCode) }
        XCTAssertEqual(codes, ["r02-g24.level", "r02-g24.action", "r02-g24.budget", "r02-g24.stage", "r02-g24.stale",
                               "r02-g24.newer-schema", "r02-g24.malformed"])
        var failureCodes: [String] = []
        let failures: [CrystalQuarryFailure] = [
            .energy(step: 0, plane: Self.h1, piece: Self.c(0, 0), cost: 1, energyLeft: 0), .cleaved(step: 0, seam: 0),
            .carried(piece: Self.c(0, 0), node: 0), .collapse(piece: Self.c(0, 0)), .buried(node: 0),
        ]
        for failure in failures { failureCodes.append(failure.code) }
        XCTAssertEqual(failureCodes, ["energy", "gem", "gem", "collapse", "buried"])
    }
}
