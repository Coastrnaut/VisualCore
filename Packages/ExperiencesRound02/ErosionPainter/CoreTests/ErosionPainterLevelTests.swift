// ErosionPainterLevelTests — feature 521 (R02-G23-01) T-R02G2301-002 (FR-R02G2301-001 … 006, 010, 012, 014, 015;
// SC-R02G2301-001, 003, 004, 005). Ranges, every level refusal, the stored form, drains and order, hand cases of ties,
// flat ground, outlets, capacity, deposition, the cut limit, the floor clamp and pits, the judge order, the ledger on
// fixtures, the fixtures and the words. Explicit types, plain loops.
import Foundation
import XCTest
@testable import ErosionPainterCore

/// The default canyon of the hand levels: (1, 0) draining east at height 4.
private let handCanyon = ErosionPainterCanyonCell(cell: ErosionPainterCell(column: 1, row: 0), drain: .east,
                                                  targetHeight: 4)

final class ErosionPainterLevelTests: XCTestCase {
    typealias Cell = ErosionPainterCell
    typealias Direction = ErosionPainterDirection
    typealias Canyon = ErosionPainterCanyonCell
    typealias Level = ErosionPainterLevel

    /// The default canyon of the hand levels.
    static let canyonCell = handCanyon

    /// A 4 × 4 hand level: row 0 as given, rows 1 … 3 at height 20, the outlet (3, 0); the rest as given (probe: may
    /// already win).
    static func hand(_ row0: [Int], floor: Int = 0, ridges: [ErosionPainterRidge] = [], basin: [Cell] = [],
                     canyon: [Canyon] = [handCanyon], drainageTolerance: Int = 0, depthTolerance: Int = 0,
                     fixedRain: [Cell] = [], rain: Int = 2, rate: Int = 1, capacity: Int = 1,
                     epochs: Int = 1) throws -> Level {
        let wall: [Int] = [20, 20, 20, 20]
        return try Level(id: "hand", seed: 1, difficulty: 1, width: 4, height: 4, heights: [row0, wall, wall, wall],
                         floor: floor, ceiling: 60, outlets: [Cell(column: 3, row: 0)], ridges: ridges, basin: basin,
                         canyon: canyon, drainageTolerance: drainageTolerance, depthTolerance: depthTolerance,
                         editable: [], reserve: 4, maxClouds: 2, fixedRain: fixedRain, rainAmount: rain,
                         erosionRate: rate, capacity: capacity, epochs: epochs, budget: 8, tutorial: false,
                         refusingAWin: false)
    }

    /// One cloud on (0, 0).
    static let cloud = ErosionPainterArrangement(edits: [], clouds: [Cell(column: 0, row: 0)])

    // MARK: Ranges and directions

    func testRanges() {
        XCTAssertEqual(Level.schema, 1)
        XCTAssertEqual(Level.difficulties, 1...5)
        XCTAssertEqual(Level.sides, 4...16)
        XCTAssertEqual(Level.floors, 0...59)
        XCTAssertEqual(Level.ceilingLimit, 60)
        XCTAssertEqual(Level.outletCounts, 1...3)
        XCTAssertEqual(Level.canyonCounts, 1...32)
        XCTAssertEqual(Level.drainageTolerances, 0...2)
        XCTAssertEqual(Level.depthTolerances, 0...4)
        XCTAssertEqual(Level.reserves, 0...64)
        XCTAssertEqual(Level.cloudLimits, 0...6)
        XCTAssertEqual(Level.fixedRainCounts, 0...8)
        XCTAssertEqual(Level.rainAmounts, 1...8)
        XCTAssertEqual(Level.erosionRates, 1...4)
        XCTAssertEqual(Level.capacityLimit, 8)
        XCTAssertEqual(Level.epochRange, 1...32)
        XCTAssertEqual(Level.budgets, 1...24)
    }

    func testDirectionsAndCells() {
        var columns: [Int] = []
        var rows: [Int] = []
        for d in Direction.allCases {
            columns.append(d.offset.column)
            rows.append(d.offset.row)
        }
        XCTAssertEqual(columns, [0, 1, 0, -1])
        XCTAssertEqual(rows, [-1, 0, 1, 0])
        XCTAssertEqual(Cell(column: 2, row: 2).moved(.west), Cell(column: 1, row: 2))
        XCTAssertTrue(Cell(column: 5, row: 0) < Cell(column: 0, row: 1))
        XCTAssertFalse(Cell(column: 0, row: 1) < Cell(column: 5, row: 0))
        let arrangement = ErosionPainterArrangement(
            edits: [ErosionPainterEdit(cell: Cell(column: 2, row: 1), delta: 1),
                    ErosionPainterEdit(cell: Cell(column: 0, row: 1), delta: -1),
                    ErosionPainterEdit(cell: Cell(column: 2, row: 1), delta: -1)],
            clouds: [Cell(column: 1, row: 1), Cell(column: 0, row: 1), Cell(column: 1, row: 1)])
        XCTAssertEqual(arrangement.edits, [ErosionPainterEdit(cell: Cell(column: 0, row: 1), delta: -1)])
        XCTAssertEqual(arrangement.clouds, [Cell(column: 0, row: 1), Cell(column: 1, row: 1)])
        XCTAssertEqual(arrangement.delta(at: Cell(column: 0, row: 1)), -1)
        XCTAssertEqual(arrangement.delta(at: Cell(column: 2, row: 1)), 0)
    }

    // MARK: Drains and order

    func testDrainsTiesFlatGroundAndOutlets() throws {
        let level = try Self.hand([9, 3, 3, 1])
        let heights: [[Int]] = [[9, 3, 3, 1], [3, 5, 3, 20], [9, 4, 9, 20], [9, 9, 9, 9]]
        let drains = ErosionPainterErosion.drains(heights, level: level)
        XCTAssertEqual(drains[0][0], .toward(.east), "east and south both drop 6: the lower direction wins")
        XCTAssertEqual(drains[1][1], .toward(.north), "north, east and west drop 2: north wins")
        XCTAssertEqual(drains[1][2], .pit, "an equal neighbour is not lower: flat ground is a pit")
        XCTAssertEqual(drains[0][1], .pit)
        XCTAssertEqual(drains[0][2], .toward(.east))
        XCTAssertEqual(drains[0][3], .outlet(0))
        XCTAssertEqual(drains[1][0], .pit)
        XCTAssertEqual(drains[2][1], .pit)
    }

    func testOrderIsDescendingHeightThenRowAndColumn() {
        let order = ErosionPainterErosion.order([[3, 5, 5], [1, 5, 0]])
        let expected: [Cell] = [Cell(column: 1, row: 0), Cell(column: 2, row: 0), Cell(column: 1, row: 1),
                                Cell(column: 0, row: 0), Cell(column: 0, row: 1), Cell(column: 2, row: 1)]
        XCTAssertEqual(order, expected)
    }

    // MARK: Erosion hand cases

    func testTheCellRule() {
        let over = ErosionPainterErosion.transfer(flow: 2, load: 7, cut: 5, rate: 1, capacity: 3, pit: false)
        XCTAssertEqual(over.eroded, 0)
        XCTAssertEqual(over.deposited, 1, "a load over capacity drops the excess")
        XCTAssertEqual(over.out, 6)
        let full = ErosionPainterErosion.transfer(flow: 2, load: 6, cut: 5, rate: 1, capacity: 3, pit: false)
        XCTAssertEqual(full.eroded, 0)
        XCTAssertEqual(full.deposited, 0, "a load exactly at capacity drops nothing")
        XCTAssertEqual(full.out, 6)
        let pit = ErosionPainterErosion.transfer(flow: 3, load: 5, cut: 9, rate: 2, capacity: 4, pit: true)
        XCTAssertEqual(pit.eroded, 0)
        XCTAssertEqual(pit.deposited, 5)
        XCTAssertEqual(pit.out, 0)
        let rate = ErosionPainterErosion.transfer(flow: 3, load: 0, cut: 9, rate: 2, capacity: 4, pit: false)
        XCTAssertEqual(rate.eroded, 6, "k · F binds")
        let cut = ErosionPainterErosion.transfer(flow: 3, load: 0, cut: 1, rate: 2, capacity: 4, pit: false)
        XCTAssertEqual(cut.eroded, 1, "the cut limit binds")
        let room = ErosionPainterErosion.transfer(flow: 3, load: 10, cut: 9, rate: 2, capacity: 4, pit: false)
        XCTAssertEqual(room.eroded, 2, "the capacity left binds")
    }

    func testTheCutLimitStopsAtTheReceiver() throws {
        let level = try Self.hand([9, 8, 3, 1], rain: 4, rate: 2, capacity: 4)
        let report = ErosionPainterErosion.report(level, arrangement: Self.cloud)
        let epoch = try XCTUnwrap(report.epochs.first)
        XCTAssertEqual(epoch.flow[0], [4, 4, 4, 4])
        XCTAssertEqual(epoch.eroded[0], [1, 5, 2, 1])
        XCTAssertEqual(epoch.deposited[0], [0, 0, 0, 0])
        XCTAssertEqual(epoch.exported, 9)
        XCTAssertEqual(report.finalHeights[0], [8, 3, 1, 0])
        XCTAssertEqual(report.ledger, ErosionPainterLedger(ground: 252, reserve: 4, exported: 9))
        XCTAssertEqual(report.ledger.total, level.materialTotal)
    }

    func testTheFloorClampsAnOutlet() throws {
        let level = try Self.hand([9, 8, 3, 1], floor: 1, rain: 4, rate: 2, capacity: 4)
        let report = ErosionPainterErosion.report(level, arrangement: Self.cloud)
        let epoch = try XCTUnwrap(report.epochs.first)
        XCTAssertEqual(epoch.eroded[0], [1, 5, 2, 0], "an outlet at the floor cuts nothing")
        XCTAssertEqual(epoch.exported, 8)
        XCTAssertEqual(report.finalHeights[0], [8, 3, 1, 1])
        XCTAssertEqual(report.ledger.total, level.materialTotal)
    }

    func testCapacityFullCarriesWithoutCutting() throws {
        let level = try Self.hand([9, 6, 3, 1])
        let report = ErosionPainterErosion.report(level, arrangement: Self.cloud)
        let epoch = try XCTUnwrap(report.epochs.first)
        XCTAssertEqual(epoch.eroded[0], [2, 0, 0, 0])
        XCTAssertEqual(epoch.exported, 2)
        XCTAssertEqual(report.finalHeights[0], [7, 6, 3, 1])
    }

    func testAPitKeepsAllItReceives() throws {
        let level = try Self.hand([9, 5, 7, 1], capacity: 2)
        let report = ErosionPainterErosion.report(level, arrangement: Self.cloud)
        let epoch = try XCTUnwrap(report.epochs.first)
        XCTAssertEqual(epoch.drains[0][1], .pit)
        XCTAssertEqual(epoch.flow[0], [2, 2, 0, 0])
        XCTAssertEqual(epoch.eroded[0], [2, 0, 0, 0])
        XCTAssertEqual(epoch.deposited[0], [0, 2, 0, 0])
        XCTAssertEqual(epoch.exported, 0)
        XCTAssertEqual(report.finalHeights[0], [7, 7, 7, 1])
        XCTAssertEqual(report.ledger.total, level.materialTotal)
        let dry = ErosionPainterErosion.report(level, arrangement: level.start)
        XCTAssertEqual(dry.finalHeights, dry.startHeights, "no rain moves nothing")
    }

    // MARK: Judge order

    func testFloodIsJudgedAfterRoutingAndBeforeTheRidge() throws {
        let ridge = ErosionPainterRidge(cell: Cell(column: 0, row: 0), guardHeight: 8)
        let level = try Self.hand([9, 5, 7, 1], ridges: [ridge], basin: [Cell(column: 1, row: 0)], capacity: 2,
                                  epochs: 3)
        let report = ErosionPainterErosion.report(level, arrangement: Self.cloud)
        XCTAssertEqual(report.failure, .flood(epoch: 1, cell: Cell(column: 1, row: 0), flow: 2))
        XCTAssertEqual(report.epochs.count, 1, "a failure ends the run after its epoch")
        XCTAssertEqual(report.basinWater, 2)
        XCTAssertEqual(report.ledger.total, level.materialTotal)
        // One unit lower on the far side, the basin cell drains east and never pools.
        let drained = try Self.hand([9, 5, 4, 1], basin: [Cell(column: 1, row: 0)], capacity: 2)
        let open = ErosionPainterErosion.report(drained, arrangement: Self.cloud)
        XCTAssertNil(open.failure)
        XCTAssertEqual(open.basinWater, 0)
        XCTAssertEqual(open.finalHeights[0], [7, 4, 3, 1])
    }

    func testARidgeOneUnitEitherSideOfItsGuard() throws {
        let worn = try Self.hand([9, 5, 7, 1], ridges: [ErosionPainterRidge(cell: Cell(column: 0, row: 0),
                                                                            guardHeight: 8)],
                                 capacity: 2, epochs: 3)
        let report = ErosionPainterErosion.report(worn, arrangement: Self.cloud)
        XCTAssertEqual(report.failure, .ridge(epoch: 1, cell: Cell(column: 0, row: 0), height: 7, guardHeight: 8))
        XCTAssertEqual(report.epochs.count, 1)
        let held = try Self.hand([9, 5, 7, 1], ridges: [ErosionPainterRidge(cell: Cell(column: 0, row: 0),
                                                                            guardHeight: 7)],
                                 capacity: 2)
        let kept = ErosionPainterErosion.report(held, arrangement: Self.cloud)
        XCTAssertEqual(kept.failure?.code, "drainage", "a ridge exactly at its guard holds")
    }

    func testDrainageThenDepth() throws {
        // Final row 0: 7 7 7 1, so (1, 0) is a pit; its target is east at height 4.
        let strict = try Self.hand([9, 5, 7, 1], capacity: 2)
        XCTAssertEqual(ErosionPainterErosion.report(strict, arrangement: Self.cloud).failure,
                       .drainage(cell: Cell(column: 1, row: 0), drain: .pit, target: .east, mismatches: 1,
                                 tolerance: 0))
        let tolerant = try Self.hand([9, 5, 7, 1], drainageTolerance: 1, depthTolerance: 2, capacity: 2)
        XCTAssertEqual(ErosionPainterErosion.report(tolerant, arrangement: Self.cloud).failure,
                       .depth(cell: Cell(column: 1, row: 0), height: 7, target: 4, tolerance: 2))
        let atTolerance = try Self.hand([9, 5, 7, 1], drainageTolerance: 1, depthTolerance: 3, capacity: 2)
        XCTAssertNil(ErosionPainterErosion.report(atTolerance, arrangement: Self.cloud).failure,
                     "a depth exactly at the tolerance passes")
        // Two mismatches against a tolerance of one: the first in canyon order is named.
        let two: [Canyon] = [Canyon(cell: Cell(column: 2, row: 0), drain: .west, targetHeight: 7), Self.canyonCell]
        let both = try Self.hand([9, 5, 7, 1], canyon: two, drainageTolerance: 1, capacity: 2)
        XCTAssertEqual(ErosionPainterErosion.report(both, arrangement: Self.cloud).failure,
                       .drainage(cell: Cell(column: 2, row: 0), drain: .toward(.east), target: .west, mismatches: 2,
                                 tolerance: 1))
    }

    // MARK: Level refusals

    func testEveryLevelRefusal() {
        let wall: [Int] = [20, 20, 20, 20]
        let base: [[Int]] = [[9, 6, 3, 1], wall, wall, wall]
        let ridgeAt00 = ErosionPainterRidge(cell: Cell(column: 0, row: 0), guardHeight: 0)
        func refusal(id: String = "a", difficulty: Int = 1, width: Int = 4, height: Int = 4, heights: [[Int]]? = nil,
                     floor: Int = 0, ceiling: Int = 60, outlets: [Cell] = [Cell(column: 3, row: 0)],
                     ridges: [ErosionPainterRidge] = [], basin: [Cell] = [], canyon: [Canyon] = [handCanyon],
                     drainageTolerance: Int = 0, depthTolerance: Int = 0,
                     editable: [Cell] = [Cell(column: 1, row: 0), Cell(column: 2, row: 0)], reserve: Int = 4,
                     maxClouds: Int = 1, fixedRain: [Cell] = [], rainAmount: Int = 2, erosionRate: Int = 1,
                     capacity: Int = 2, epochs: Int = 2, budget: Int = 4) -> String? {
            do {
                _ = try Level(id: id, seed: 0, difficulty: difficulty, width: width, height: height,
                              heights: heights ?? base, floor: floor, ceiling: ceiling, outlets: outlets,
                              ridges: ridges, basin: basin, canyon: canyon, drainageTolerance: drainageTolerance,
                              depthTolerance: depthTolerance, editable: editable, reserve: reserve,
                              maxClouds: maxClouds, fixedRain: fixedRain, rainAmount: rainAmount,
                              erosionRate: erosionRate, capacity: capacity, epochs: epochs, budget: budget,
                              tutorial: false)
                return nil
            } catch {
                if case let .level(name) = error { return name }
                return error.reasonCode
            }
        }
        XCTAssertNil(refusal())
        XCTAssertEqual(refusal(id: "Bad"), "id")
        XCTAssertEqual(refusal(difficulty: 6), "difficulty")
        XCTAssertEqual(refusal(width: 3), "width")
        XCTAssertEqual(refusal(height: 17), "height")
        XCTAssertEqual(refusal(floor: 60), "floor")
        XCTAssertEqual(refusal(ceiling: 0), "ceiling")
        XCTAssertEqual(refusal(ceiling: 61), "ceiling")
        XCTAssertEqual(refusal(heights: [[9, 6, 3, 1], wall, wall]), "heights")
        XCTAssertEqual(refusal(heights: [[9, 6, 3], wall, wall, wall]), "heights")
        XCTAssertEqual(refusal(ceiling: 19), "heights")
        XCTAssertEqual(refusal(floor: 2), "heights")
        XCTAssertEqual(refusal(outlets: []), "outlet count")
        let four: [Cell] = [Cell(column: 3, row: 0), Cell(column: 3, row: 1), Cell(column: 3, row: 2),
                            Cell(column: 3, row: 3)]
        XCTAssertEqual(refusal(outlets: four), "outlet count")
        XCTAssertEqual(refusal(outlets: [Cell(column: 4, row: 0)]), "outlet")
        XCTAssertEqual(refusal(outlets: [Cell(column: 3, row: 0), Cell(column: 3, row: 0)]), "outlet")
        XCTAssertEqual(refusal(outlets: [Cell(column: 1, row: 1)]), "outlet edge")
        XCTAssertEqual(refusal(ridges: [ErosionPainterRidge(cell: Cell(column: 0, row: 4), guardHeight: 0)]),
                       "ridge")
        XCTAssertEqual(refusal(ridges: [ridgeAt00, ridgeAt00]), "ridge")
        XCTAssertEqual(refusal(ridges: [ErosionPainterRidge(cell: Cell(column: 0, row: 0), guardHeight: 61)]),
                       "ridge guard")
        XCTAssertEqual(refusal(ridges: [ErosionPainterRidge(cell: Cell(column: 3, row: 0), guardHeight: 0)]),
                       "ridge on outlet")
        XCTAssertEqual(refusal(basin: [Cell(column: 0, row: 1), Cell(column: 0, row: 1)]), "basin")
        XCTAssertEqual(refusal(basin: [Cell(column: 3, row: 0)]), "basin on outlet")
        XCTAssertEqual(refusal(ridges: [ridgeAt00], basin: [Cell(column: 0, row: 0)]), "basin on ridge")
        XCTAssertEqual(refusal(canyon: []), "canyon count")
        XCTAssertEqual(refusal(canyon: [Self.canyonCell, Self.canyonCell]), "canyon")
        XCTAssertEqual(refusal(canyon: [Canyon(cell: Cell(column: 3, row: 0), drain: .west, targetHeight: 1)]),
                       "canyon on outlet")
        XCTAssertEqual(refusal(ridges: [ridgeAt00],
                               canyon: [Canyon(cell: Cell(column: 0, row: 0), drain: .east, targetHeight: 1)]),
                       "canyon on ridge")
        XCTAssertEqual(refusal(canyon: [Canyon(cell: Cell(column: 1, row: 0), drain: .east, targetHeight: 61)]),
                       "canyon height")
        XCTAssertEqual(refusal(canyon: [Canyon(cell: Cell(column: 1, row: 0), drain: .north, targetHeight: 4)]),
                       "canyon drain")
        XCTAssertEqual(refusal(drainageTolerance: 3), "drainage tolerance")
        XCTAssertEqual(refusal(depthTolerance: 5), "depth tolerance")
        XCTAssertEqual(refusal(editable: [Cell(column: -1, row: 0)]), "editable")
        XCTAssertEqual(refusal(editable: [Cell(column: 3, row: 0)]), "editable on outlet")
        XCTAssertEqual(refusal(ridges: [ErosionPainterRidge(cell: Cell(column: 2, row: 0), guardHeight: 0)]),
                       "editable on ridge")
        XCTAssertEqual(refusal(reserve: 65), "reserve")
        XCTAssertEqual(refusal(maxClouds: 7), "max clouds")
        var nine: [Cell] = [Cell(column: 0, row: 0)]
        for row in 1...2 {
            for column in 0..<4 { nine.append(Cell(column: column, row: row)) }
        }
        XCTAssertEqual(refusal(fixedRain: nine), "fixed rain count")
        XCTAssertEqual(refusal(fixedRain: [Cell(column: 0, row: 4)]), "fixed rain")
        XCTAssertEqual(refusal(fixedRain: [Cell(column: 3, row: 0)]), "fixed rain on outlet")
        XCTAssertEqual(refusal(rainAmount: 0), "rain amount")
        XCTAssertEqual(refusal(erosionRate: 5), "erosion rate")
        XCTAssertEqual(refusal(erosionRate: 2, capacity: 1), "capacity")
        XCTAssertEqual(refusal(capacity: 9), "capacity")
        XCTAssertEqual(refusal(epochs: 33), "epochs")
        XCTAssertEqual(refusal(budget: 0), "budget")
        XCTAssertEqual(refusal(editable: [], maxClouds: 0, fixedRain: [Cell(column: 0, row: 0)]), "nothing playable")
        XCTAssertEqual(refusal(maxClouds: 0), "no rain")
        XCTAssertEqual(refusal(canyon: [Canyon(cell: Cell(column: 1, row: 0), drain: .east, targetHeight: 6)]),
                       "already won")
    }

    // MARK: Stored form

    func testTheStoredFormRoundTripsAndRefusesDamage() throws {
        let fixtures = ErosionPainterFixture.all(count: 20)
        XCTAssertEqual(fixtures.count, 20)
        for fixture in fixtures {
            let data = fixture.level.encoded()
            XCTAssertEqual(try Level.decode(data), fixture.level)
            XCTAssertEqual(try JSONDecoder().decode(Level.self, from: data), fixture.level)
        }
        let level = fixtures[0].level
        let text = String(decoding: level.encoded(), as: UTF8.self)
        XCTAssertTrue(text.hasPrefix("{\"basin\":"), "sorted keys")
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: level.encoded()) as? [String: Any])
        let keys: [String] = json.keys.sorted()
        XCTAssertEqual(keys, ["basin", "budget", "canyon", "capacity", "ceiling", "depthTolerance", "difficulty",
                              "drainageTolerance", "editable", "epochs", "erosionRate", "fingerprint", "fixedRain",
                              "floor", "height", "heights", "id", "maxClouds", "outlets", "rainAmount", "reserve",
                              "ridges", "schema", "seed", "tutorial", "width"])
        let original = json
        json["epochs"] = (json["epochs"] as? Int ?? 1) % 32 + 1
        let edited = try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
        XCTAssertEqual(Self.code { try Level.decode(edited) }, "r02-g23.malformed", "fingerprint mismatch")
        json["schema"] = 2
        let newer = try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
        XCTAssertEqual(Self.code { try Level.decode(newer) }, "r02-g23.newer-schema")
        json["schema"] = 1
        json["rainAmount"] = 99
        let invalid = try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
        XCTAssertEqual(Self.code { try Level.decode(invalid) }, "r02-g23.level")
        XCTAssertEqual(Self.code { try Level.decode(Data("{".utf8)) }, "r02-g23.malformed")
        json["schema"] = 0
        let older = try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
        XCTAssertEqual(Self.code { try Level.decode(older) }, "r02-g23.malformed")
        var missing = original
        missing.removeValue(forKey: "reserve")
        let lacking = try JSONSerialization.data(withJSONObject: missing, options: [.sortedKeys])
        XCTAssertEqual(Self.code { try Level.decode(lacking) }, "r02-g23.malformed")
        XCTAssertThrowsError(try JSONDecoder().decode(Level.self, from: edited))
    }

    static func code(_ body: () throws -> ErosionPainterLevel) -> String? {
        do { _ = try body(); return nil } catch let error as ErosionPainterError { return error.reasonCode } catch {
            return "\(error)"
        }
    }

    // MARK: Ledger, fixtures and words

    func testTheLedgerIsExactAfterEveryEpochOnFixtures() {
        for fixture in ErosionPainterFixture.all(count: 100) {
            let level = fixture.level
            let arrangements: [ErosionPainterArrangement] = [fixture.winning, level.start]
            for arrangement in arrangements {
                let report = ErosionPainterErosion.report(level, arrangement: arrangement)
                let reserve: Int = level.reserveLeft(with: arrangement)
                var exported = 0
                for epoch in report.epochs {
                    var ground = 0
                    for line in epoch.heights {
                        for value in line { ground += value }
                    }
                    XCTAssertEqual(ground + reserve + exported, level.materialTotal)
                    exported += epoch.exported
                }
                XCTAssertEqual(report.ledger.exported, exported)
                XCTAssertEqual(report.ledger.total, level.materialTotal)
            }
        }
    }

    func testFixturesWinWithTheirKnownArrangementAndNotAtTheStart() {
        let fixtures = ErosionPainterFixture.all(count: 500)
        XCTAssertEqual(fixtures.count, 500)
        for fixture in fixtures {
            XCTAssertTrue(ErosionPainterErosion.report(fixture.level, arrangement: fixture.winning).wins)
            XCTAssertFalse(fixture.level.startReport.wins)
            XCTAssertLessThanOrEqual(fixture.winningActions, fixture.level.budget)
            XCTAssertGreaterThanOrEqual(fixture.level.reserveLeft(with: fixture.winning), 0)
            XCTAssertLessThanOrEqual(fixture.winning.clouds.count, fixture.level.maxClouds)
        }
        XCTAssertEqual(ErosionPainterFixture.all(count: 5).map { $0.level.fingerprint },
                       ErosionPainterFixture.all(count: 5).map { $0.level.fingerprint }, "deterministic")
    }

    func testWords() throws {
        let level = try Self.hand([9, 5, 7, 1], capacity: 2)
        let report = ErosionPainterErosion.report(level, arrangement: Self.cloud)
        XCTAssertEqual(level.cellDescription(Cell(column: 0, row: 0), arrangement: Self.cloud, report: report),
                       "(0, 0): height 9, drains east, flow 2, rain cloud")
        XCTAssertEqual(level.cellDescription(Cell(column: 1, row: 0), arrangement: Self.cloud, report: report),
                       "(1, 0): height 5, pools here, flow 2, canyon target 4")
        XCTAssertEqual(level.cellDescription(Cell(column: 3, row: 0), arrangement: Self.cloud, report: report),
                       "(3, 0): height 1, drains off the land at outlet 1, flow 0")
        XCTAssertEqual(level.cellDescription(Cell(column: 4, row: 0), arrangement: Self.cloud, report: report),
                       "(4, 0): off the board")
        XCTAssertEqual(level.failureDescription(.ridge(epoch: 5, cell: Cell(column: 1, row: 1), height: 7,
                                                       guardHeight: 8)),
                       "ridge (1, 1) worn to 7, below its guard 8, on epoch 5")
        XCTAssertEqual(level.failureDescription(.flood(epoch: 1, cell: Cell(column: 1, row: 0), flow: 2)),
                       "flood basin (1, 0) floods with flow 2 on epoch 1")
        XCTAssertEqual(level.failureDescription(.drainage(cell: Cell(column: 1, row: 0), drain: .pit, target: .east,
                                                          mismatches: 1, tolerance: 0)),
                       "canyon (1, 0) pools here instead of draining east; 1 canyon cell off the target drainage, "
                           + "tolerance 0")
        XCTAssertEqual(level.failureDescription(.depth(cell: Cell(column: 5, row: 3), height: 3, target: 2,
                                                       tolerance: 1)),
                       "canyon (5, 3) depth 3 of target 2, tolerance 1")
        XCTAssertEqual(level.ledgerDescription(ErosionPainterLedger(ground: 380, reserve: 20, exported: 12)),
                       "ledger 412: ground 380, reserve 20, exported 12")
        XCTAssertEqual(level.ledgerDescription(ErosionPainterLedger(ground: 15_000, reserve: 64, exported: 360)),
                       "ledger 15 424: ground 15 000, reserve 64, exported 360")
        XCTAssertEqual(level.progressDescription(report: report, actionsLeft: 4),
                       "canyon 0 of 1 cells on target; ridges held; basin dry; 4 actions left")
        let worn = try Self.hand([9, 5, 7, 1], ridges: [ErosionPainterRidge(cell: Cell(column: 0, row: 0),
                                                                            guardHeight: 8)],
                                 capacity: 2)
        XCTAssertEqual(worn.progressDescription(report: ErosionPainterErosion.report(worn, arrangement: Self.cloud),
                                                actionsLeft: 1),
                       "canyon 0 of 1 cells on target; ridge (0, 0) worn to 7, below its guard 8, on epoch 1; "
                           + "basin dry; 1 action left")
        let flooded = try Self.hand([9, 5, 7, 1], basin: [Cell(column: 1, row: 0)], capacity: 2)
        let floodReport = ErosionPainterErosion.report(flooded, arrangement: Self.cloud)
        XCTAssertEqual(flooded.progressDescription(report: floodReport, actionsLeft: 4),
                       "canyon 0 of 1 cells on target; ridges held; basin floods, flow 2; 4 actions left")
        XCTAssertEqual(Direction.west.words, "west")
        XCTAssertEqual(ErosionPainterDrain.toward(.south).words, "drains south")
        XCTAssertEqual(ErosionPainterError.newerSchema(2).reasonCode, "r02-g23.newer-schema")
        XCTAssertEqual(ErosionPainterFailure.depth(cell: Cell(column: 0, row: 0), height: 1, target: 2,
                                                   tolerance: 0).code, "depth")
    }
}
