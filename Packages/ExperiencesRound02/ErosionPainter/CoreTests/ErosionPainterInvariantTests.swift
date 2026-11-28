// ErosionPainterInvariantTests — feature 521 (R02-G23-01) T-R02G2301-006 (FR-R02G2301-013; the source's invariants
// R2-G23-INV-01 … 05 and INV-07 … 10 on Erosion Painter), modelled on MyceliumArchitectInvariantTests (feature 511).
// Each named test gives a direct boundary example and a seeded check of neighbouring inputs (seed 2,526: fixtures drawn
// from it, random arrangements and traces, an epoch count one either side, an action budget one either side, a ridge
// guard one unit above the lowest height the ridge reaches, a depth or drainage tolerance one below the run's value,
// one height edit one unit either way, a level seed one step on, a byte of a stored level changed or the form
// truncated).
// How each invariant maps onto this kernel (INV-06 content and INV-12 novelty belong to R02-G23-02; INV-11 is
// superseded by the free tier):
// - INV-01 Time: erosion counts whole epochs, never a clock; the same arrangement gives the same report however often
//   or late it is computed; a ridge that holds for one epoch is worn below its guard on the second; a run of p epochs
//   is the first p epochs of a run of p + 1; the kernel sources hold no clock or random source.
// - INV-02 Input budget: the action that spends the last one is accepted, the next refused `budget`, the run still
//   accepted; stale before action before budget; refusals change nothing.
// - INV-03 Goal: a run wins exactly when no basin pit takes water, no ridge falls below its guard, at most t_d canyon
//   drains miss and every canyon depth is within t_h; a guard at the lowest ridge height wins, one above fails `ridge`;
//   a tolerance at the run's value wins, one below fails `depth` or `drainage`; a start that would win is refused.
// - INV-04 Repeatability: replaying the records reproduces every fingerprint and the outcome; a trace with a record
//   removed, or replayed on a level with another seed, is refused `malformed`.
// - INV-05 Undo: undo restores the exact previous fingerprint, from failed too; redo the later one; a won run is final;
//   nothing is undone while paused or when there is nothing to undo.
// - INV-07 Failure honesty: every failure has a code, names its epoch, cell and values and has words; each failure is
//   the first one by the judge's order; the play never changes the arrangement on its own.
// - INV-08 Stability: every report value is bounded and exact (heights at or above the floor, the ledger total equal
//   to the level's ground plus reserve, every epoch's rain reaching a sink, eroded minus deposited equal to exported,
//   each epoch's heights the last one's minus eroded plus deposited); one edit one unit either way moves one start
//   height by one and keeps the ledger.
// - INV-09 Save: stored levels round-trip byte for byte; every truncation and every sampled one-byte edit is refused;
//   a stored record trace replays to the same play.
// - INV-10 Renderer purity: the report depends only on the level's rules and the arrangement; reading words or
//   descriptions changes nothing; the id, seed, difficulty, action budget and tutorial never change it.
// Test data uses explicit types and plain loops (CI type-check rule).
import Foundation
import XCTest
import VisualCoreSimulation
@testable import ErosionPainterCore

/// The invariant tests of Erosion Painter's rule kernel (FR-R02G2301-013).
final class ErosionPainterInvariantTests: XCTestCase {
    /// A cell.
    typealias Cell = ErosionPainterCell
    /// A level.
    typealias Level = ErosionPainterLevel
    /// A play.
    typealias Play = ErosionPainterPlay
    /// An arrangement.
    typealias Arrangement = ErosionPainterArrangement
    /// A height edit.
    typealias Edit = ErosionPainterEdit
    /// A ridge.
    typealias Ridge = ErosionPainterRidge
    /// A report.
    typealias Report = ErosionPainterReport
    /// An epoch.
    typealias Epoch = ErosionPainterEpoch
    /// A failure.
    typealias Failure = ErosionPainterFailure
    /// A refusal.
    typealias Refusal = ErosionPainterError
    /// An action.
    typealias Action = ErosionPainterAction
    /// A fixture.
    typealias Fixture = ErosionPainterFixture

    /// The invariant (neighbouring-input) seed.
    static let seed: UInt64 = 2_526

    /// A fingerprint that is never the current one.
    static let staleFingerprint: String = String(repeating: "0", count: 64)

    /// The fixtures of the invariant seed (computed once).
    static let fixtures: [Fixture] = Fixture.all(count: 12, seed: seed)

    /// The hand level's winning arrangement: (1, 0) lowered one unit.
    static let lowered = Arrangement(edits: [Edit(cell: Cell(column: 1, row: 0), delta: -1)], clouds: [])

    // MARK: Helpers

    /// A hand level: a 4 × 4 board at height 10 with the outlet (0, 0) at 8 and a ridge (2, 0) at 11 under fixed rain
    /// (1 unit; k = q = 1); canyon (1, 0) draining west to depth 9 (tolerances 0); basin (3, 3); editable (1, 0) and
    /// (1, 1). From the start the rain runs east off the ridge: (2, 0) wears to 10 and (3, 0) silts to 11 on epoch 1,
    /// so the run fails `depth` at (1, 0) (10 against 9). With (1, 0) lowered the rain runs west and is exported:
    /// (2, 0) wears to 10 on epoch 1 and to 9 on epoch 2, (1, 0) stays 9 draining west, and the run wins while the
    /// guard is at most the ridge's height (Σ heights 159; ledger total 159 + reserve).
    static func hand(guardHeight: Int = 9, epochs: Int = 2, depthTolerance: Int = 0, reserve: Int = 2,
                     budget: Int = 3) throws -> Level {
        var heights: [[Int]] = []
        for _ in 0..<4 { heights.append([10, 10, 10, 10]) }
        heights[0][0] = 8
        heights[0][2] = 11
        let canyon: [ErosionPainterCanyonCell] = [
            ErosionPainterCanyonCell(cell: Cell(column: 1, row: 0), drain: .west, targetHeight: 9)
        ]
        return try Level(id: "hand", seed: 1, difficulty: 1, width: 4, height: 4, heights: heights, floor: 0,
                         ceiling: 20, outlets: [Cell(column: 0, row: 0)],
                         ridges: [Ridge(cell: Cell(column: 2, row: 0), guardHeight: guardHeight)],
                         basin: [Cell(column: 3, row: 3)], canyon: canyon, drainageTolerance: 0,
                         depthTolerance: depthTolerance,
                         editable: [Cell(column: 1, row: 0), Cell(column: 1, row: 1)], reserve: reserve,
                         maxClouds: 1, fixedRain: [Cell(column: 2, row: 0)], rainAmount: 1, erosionRate: 1,
                         capacity: 1, epochs: epochs, budget: budget, tutorial: false)
    }

    /// `level` with the given values replaced (refused `.level` when the start would then win).
    static func rebuilt(_ level: Level, id: String? = nil, seed: UInt64? = nil, difficulty: Int? = nil,
                        ridges: [Ridge]? = nil, drainageTolerance: Int? = nil, depthTolerance: Int? = nil,
                        epochs: Int? = nil, budget: Int? = nil, tutorial: Bool? = nil) throws -> Level {
        try Level(id: id ?? level.id, seed: seed ?? level.seed, difficulty: difficulty ?? level.difficulty,
                  width: level.width, height: level.height, heights: level.heights, floor: level.floor,
                  ceiling: level.ceiling, outlets: level.outlets, ridges: ridges ?? level.ridges,
                  basin: level.basin, canyon: level.canyon,
                  drainageTolerance: drainageTolerance ?? level.drainageTolerance,
                  depthTolerance: depthTolerance ?? level.depthTolerance, editable: level.editable,
                  reserve: level.reserve, maxClouds: level.maxClouds, fixedRain: level.fixedRain,
                  rainAmount: level.rainAmount, erosionRate: level.erosionRate, capacity: level.capacity,
                  epochs: epochs ?? level.epochs, budget: budget ?? level.budget,
                  tutorial: tutorial ?? level.tutorial)
    }

    /// A play of `level` moved to `playing` (begin, and dismissTutorial when the level has one).
    static func playing(_ level: Level) throws -> Play {
        var play = Play(level: level)
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        return play
    }

    /// The refusal `body` throws, or nil when it is accepted (an error of another type is reported as malformed).
    static func refusal(_ body: () throws -> Void) -> Refusal? {
        do {
            try body()
            return nil
        } catch let refused as Refusal {
            return refused
        } catch {
            return .malformed("not a refusal: \(error)")
        }
    }

    /// Whether `refused` is an `.action` refusal (its reason text is the play's own).
    static func isAction(_ refused: Refusal?) -> Bool {
        if case .action? = refused { return true }
        return false
    }

    /// Whether `refused` is a `.level` refusal (its reason text is the initializer's own).
    static func isLevel(_ refused: Refusal?) -> Bool {
        if case .level? = refused { return true }
        return false
    }

    /// Whether `refused` is a `.malformed` refusal (its reason text is the play's or the decoder's own).
    static func isMalformed(_ refused: Refusal?) -> Bool {
        if case .malformed? = refused { return true }
        return false
    }

    /// A random arrangement action on `level` (it may be refused).
    static func randomAction(_ level: Level, _ play: Play, _ random: inout SeededRandom) -> Action {
        var cell = Cell(column: random.int(0...(level.width - 1)), row: random.int(0...(level.height - 1)))
        let roll: Int = random.int(0...4)
        if roll <= 2 && !level.editable.isEmpty {
            cell = level.editable[random.int(0...(level.editable.count - 1))]
        }
        if roll == 0 { return .raise(cell) }
        if roll == 1 { return .lower(cell) }
        if roll == 2 { return .spillway(cell) }
        if roll == 3 { return .rain(cell) }
        let clouds: [Cell] = play.arrangement.clouds
        if clouds.isEmpty { return .clearRain(cell) }
        return .clearRain(clouds[random.int(0...(clouds.count - 1))])
    }

    /// A seeded trace on `level`: `count` random arrangement actions, undos and redos (refusals ignored), then the run
    /// when `run`.
    static func randomTrace(_ level: Level, _ random: inout SeededRandom, count: Int, run: Bool) throws -> Play {
        var play: Play = try playing(level)
        for _ in 0..<count {
            let roll: Int = random.int(0...9)
            if roll == 8 {
                try? play.undo()
            } else if roll == 9 {
                try? play.redo()
            } else {
                let action: Action = randomAction(level, play, &random)
                try? play.apply(action, expecting: play.fingerprint)
            }
        }
        if run { try play.apply(.run, expecting: play.fingerprint) }
        return play
    }

    /// The fixture play driven by the known winning actions (ending with the run).
    static func winningPlay(_ fixture: Fixture) throws -> Play {
        var play: Play = try playing(fixture.level)
        for action in fixture.actions { try play.apply(action, expecting: play.fingerprint) }
        return play
    }

    /// Two arrangement actions that undo each other on `level` and are legal from the start, or nil: a lower then a
    /// raise of an editable cell above the floor, a raise then a lower of one at the floor with reserve, or a cloud
    /// placed and cleared.
    static func toggles(_ level: Level) -> [Action]? {
        for cell in level.editable {
            let height: Int = level.heights[cell.row][cell.column]
            if height - 1 >= level.floor { return [.lower(cell), .raise(cell)] }
            if height + 1 <= level.ceiling && level.reserve >= 1 { return [.raise(cell), .lower(cell)] }
        }
        if level.maxClouds >= 1 {
            for row in 0..<level.height {
                for column in 0..<level.width {
                    let cell = Cell(column: column, row: row)
                    if !level.outlets.contains(cell) && !level.fixedRain.contains(cell) {
                        return [.rain(cell), .clearRain(cell)]
                    }
                }
            }
        }
        return nil
    }

    /// The heights at the end of `epoch`: its starting heights less eroded plus deposited.
    static func after(_ epoch: Epoch) -> [[Int]] {
        var result: [[Int]] = epoch.heights
        for row in 0..<result.count {
            for column in 0..<result[row].count {
                result[row][column] += epoch.deposited[row][column] - epoch.eroded[row][column]
            }
        }
        return result
    }

    /// Σ of a grid.
    static func sum(_ grid: [[Int]]) -> Int {
        var total: Int = 0
        for row in grid { for value in row { total += value } }
        return total
    }

    /// Whether `report` failed `flood`, so its last epoch was routed but never applied.
    static func flooded(_ report: Report) -> Bool {
        if case .flood? = report.failure { return true }
        return false
    }

    /// Whether `report` has an in-epoch failure (flood or ridge), so its last epoch stopped the run.
    static func stoppedEarly(_ report: Report) -> Bool {
        if case .flood? = report.failure { return true }
        if case .ridge? = report.failure { return true }
        return false
    }

    /// The canyon cells of `level` whose final drain in `report` is not toward their target, in canyon order.
    static func mismatches(_ report: Report, _ level: Level) -> [Cell] {
        var result: [Cell] = []
        for target in level.canyon {
            let drain: ErosionPainterDrain = report.finalDrains[target.cell.row][target.cell.column]
            if drain != .toward(target.drain) { result.append(target.cell) }
        }
        return result
    }

    /// The verdict recomputed from the report's own epochs by the judge's rules (flood, ridge, drainage, depth).
    static func verdict(_ report: Report, _ level: Level) -> Bool {
        for epoch in report.epochs {
            for cell in level.basin {
                let drain: ErosionPainterDrain = epoch.drains[cell.row][cell.column]
                if drain == .pit && epoch.flow[cell.row][cell.column] > 0 { return false }
            }
            let heights: [[Int]] = after(epoch)
            for ridge in level.ridges where heights[ridge.cell.row][ridge.cell.column] < ridge.guardHeight {
                return false
            }
        }
        if report.epochs.count != level.epochs { return false }
        if mismatches(report, level).count > level.drainageTolerance { return false }
        for target in level.canyon {
            let height: Int = report.finalHeights[target.cell.row][target.cell.column]
            if abs(height - target.targetHeight) > level.depthTolerance { return false }
        }
        return true
    }

    /// Checks that `failure` names honest values for `level`, is the first failure by the judge's order and has words
    /// that say them.
    static func checkHonest(_ failure: Failure, _ level: Level, _ report: Report, file: StaticString = #filePath,
                            line: UInt = #line) {
        XCTAssertFalse(failure.code.isEmpty, file: file, line: line)
        XCTAssertEqual(report.failure, failure, file: file, line: line)
        XCTAssertFalse(report.wins, file: file, line: line)
        let words: String = level.failureDescription(failure)
        XCTAssertFalse(words.isEmpty, file: file, line: line)
        switch failure {
        case let .flood(epoch, cell, flow):
            XCTAssertEqual(failure.code, "flood", file: file, line: line)
            XCTAssertTrue((1...level.epochs).contains(epoch), file: file, line: line)
            XCTAssertTrue(level.basin.contains(cell), file: file, line: line)
            XCTAssertEqual(report.epochs.count, epoch, file: file, line: line)
            guard let last = report.epochs.last else { return XCTFail("no epoch", file: file, line: line) }
            XCTAssertEqual(last.index, epoch, file: file, line: line)
            XCTAssertEqual(last.drains[cell.row][cell.column], .pit, file: file, line: line)
            XCTAssertEqual(last.flow[cell.row][cell.column], flow, file: file, line: line)
            XCTAssertGreaterThan(flow, 0, file: file, line: line)
            for other in level.basin.sorted() where other < cell {
                let wet: Bool = last.drains[other.row][other.column] == .pit && last.flow[other.row][other.column] > 0
                XCTAssertFalse(wet, "an earlier basin cell floods", file: file, line: line)
            }
            XCTAssertTrue(words.contains(cell.words), file: file, line: line)
            XCTAssertTrue(words.contains("epoch \(epoch)"), file: file, line: line)
        case let .ridge(epoch, cell, height, guardHeight):
            XCTAssertEqual(failure.code, "ridge", file: file, line: line)
            XCTAssertTrue((1...level.epochs).contains(epoch), file: file, line: line)
            XCTAssertTrue(level.ridges.contains(Ridge(cell: cell, guardHeight: guardHeight)), file: file, line: line)
            XCTAssertLessThan(height, guardHeight, file: file, line: line)
            XCTAssertEqual(report.epochs.count, epoch, file: file, line: line)
            guard let last = report.epochs.last else { return XCTFail("no epoch", file: file, line: line) }
            let heights: [[Int]] = after(last)
            XCTAssertEqual(heights[cell.row][cell.column], height, file: file, line: line)
            for ridge in level.ridges where ridge.cell < cell {
                XCTAssertGreaterThanOrEqual(heights[ridge.cell.row][ridge.cell.column], ridge.guardHeight,
                                            file: file, line: line)
            }
            XCTAssertTrue(words.contains(cell.words), file: file, line: line)
            XCTAssertTrue(words.contains("epoch \(epoch)"), file: file, line: line)
            XCTAssertTrue(words.contains("\(height)") && words.contains("\(guardHeight)"), file: file, line: line)
        case let .drainage(cell, drain, target, count, tolerance):
            XCTAssertEqual(failure.code, "drainage", file: file, line: line)
            XCTAssertEqual(tolerance, level.drainageTolerance, file: file, line: line)
            XCTAssertGreaterThan(count, tolerance, file: file, line: line)
            XCTAssertEqual(report.epochs.count, level.epochs, file: file, line: line)
            let missed: [Cell] = mismatches(report, level)
            XCTAssertEqual(missed.count, count, file: file, line: line)
            XCTAssertTrue(missed.contains(cell), file: file, line: line)
            XCTAssertEqual(report.finalDrains[cell.row][cell.column], drain, file: file, line: line)
            XCTAssertNotEqual(drain, .toward(target), file: file, line: line)
            XCTAssertTrue(level.canyon.contains(ErosionPainterCanyonCell(cell: cell, drain: target,
                                                                         targetHeight: canyonTarget(level, cell))),
                          file: file, line: line)
            XCTAssertTrue(words.contains(cell.words), file: file, line: line)
        case let .depth(cell, height, target, tolerance):
            XCTAssertEqual(failure.code, "depth", file: file, line: line)
            XCTAssertEqual(tolerance, level.depthTolerance, file: file, line: line)
            XCTAssertEqual(report.epochs.count, level.epochs, file: file, line: line)
            XCTAssertLessThanOrEqual(mismatches(report, level).count, level.drainageTolerance, file: file, line: line)
            XCTAssertEqual(report.finalHeights[cell.row][cell.column], height, file: file, line: line)
            XCTAssertGreaterThan(abs(height - target), tolerance, file: file, line: line)
            XCTAssertEqual(canyonTarget(level, cell), target, file: file, line: line)
            // The first canyon cell (canyon order) out of tolerance.
            for entry in level.canyon {
                if entry.cell == cell { break }
                let h: Int = report.finalHeights[entry.cell.row][entry.cell.column]
                XCTAssertLessThanOrEqual(abs(h - entry.targetHeight), tolerance, file: file, line: line)
            }
            XCTAssertTrue(words.contains(cell.words), file: file, line: line)
        }
    }

    /// The target height of the canyon cell `cell` of `level` (−1 when it is not a canyon cell).
    static func canyonTarget(_ level: Level, _ cell: Cell) -> Int {
        for entry in level.canyon where entry.cell == cell { return entry.targetHeight }
        return -1
    }

    /// Checks every bound and conservation law of `report` on `level` with `arrangement`.
    static func checkBounded(_ report: Report, _ level: Level, _ arrangement: Arrangement,
                             file: StaticString = #filePath, line: UInt = #line) {
        let total: Int = sum(level.heights) + level.reserve
        XCTAssertEqual(report.startHeights, level.heights(with: arrangement), file: file, line: line)
        XCTAssertEqual(report.ledger.total, total, file: file, line: line)
        XCTAssertEqual(report.ledger.ground + report.ledger.reserve + report.ledger.exported, total,
                       file: file, line: line)
        XCTAssertEqual(report.ledger.reserve, level.reserveLeft(with: arrangement), file: file, line: line)
        XCTAssertGreaterThanOrEqual(report.ledger.exported, 0, file: file, line: line)
        XCTAssertGreaterThanOrEqual(report.basinWater, 0, file: file, line: line)
        XCTAssertTrue(report.epochs.count >= 1 && report.epochs.count <= level.epochs, file: file, line: line)
        if !stoppedEarly(report) {
            XCTAssertEqual(report.epochs.count, level.epochs, file: file, line: line)
        }
        XCTAssertEqual(report.finalDrains, ErosionPainterErosion.drains(report.finalHeights, level: level),
                       file: file, line: line)
        let rain: Int = level.rainAmount * (level.fixedRain.count + arrangement.clouds.count)
        let complete: Int = flooded(report) ? report.epochs.count - 1 : report.epochs.count
        var exported: Int = 0
        var previous: [[Int]] = report.startHeights
        for i in 0..<report.epochs.count {
            let epoch: Epoch = report.epochs[i]
            XCTAssertEqual(epoch.index, i + 1, file: file, line: line)
            XCTAssertEqual(epoch.heights, previous, file: file, line: line)
            XCTAssertEqual(epoch.drains, ErosionPainterErosion.drains(epoch.heights, level: level),
                           file: file, line: line)
            XCTAssertEqual(epoch.heights.count, level.height, file: file, line: line)
            var sinks: Int = 0
            for row in 0..<level.height {
                XCTAssertEqual(epoch.heights[row].count, level.width, file: file, line: line)
                for column in 0..<level.width {
                    XCTAssertGreaterThanOrEqual(epoch.heights[row][column], level.floor, file: file, line: line)
                    XCTAssertLessThanOrEqual(epoch.heights[row][column], total, file: file, line: line)
                    let flow: Int = epoch.flow[row][column]
                    XCTAssertTrue(flow >= 0 && flow <= rain, file: file, line: line)
                    switch epoch.drains[row][column] {
                    case .toward(let direction):
                        let next: Cell = Cell(column: column, row: row).moved(direction)
                        XCTAssertTrue(next.column >= 0 && next.column < level.width && next.row >= 0
                                      && next.row < level.height, file: file, line: line)
                        XCTAssertLessThan(epoch.heights[next.row][next.column], epoch.heights[row][column],
                                          file: file, line: line)
                    case .outlet(let index):
                        XCTAssertEqual(level.outlets[index], Cell(column: column, row: row), file: file, line: line)
                        sinks += flow
                    case .pit:
                        sinks += flow
                    }
                }
            }
            XCTAssertEqual(sinks, rain, "every epoch's rain reaches one sink", file: file, line: line)
            if i < complete {
                var eroded: Int = 0
                var deposited: Int = 0
                for row in 0..<level.height {
                    for column in 0..<level.width {
                        let e: Int = epoch.eroded[row][column]
                        XCTAssertTrue(e >= 0 && e <= level.erosionRate * epoch.flow[row][column],
                                      file: file, line: line)
                        XCTAssertGreaterThanOrEqual(epoch.deposited[row][column], 0, file: file, line: line)
                        eroded += e
                        deposited += epoch.deposited[row][column]
                    }
                }
                XCTAssertEqual(eroded - deposited, epoch.exported, file: file, line: line)
                exported += epoch.exported
                previous = after(epoch)
            }
        }
        if !stoppedEarly(report) {
            XCTAssertEqual(report.ledger.exported, exported, file: file, line: line)
            XCTAssertEqual(report.finalHeights, previous, file: file, line: line)
            XCTAssertEqual(report.ledger.ground, sum(report.finalHeights), file: file, line: line)
        }
        for row in report.finalHeights {
            for value in row { XCTAssertGreaterThanOrEqual(value, level.floor, file: file, line: line) }
        }
    }

    // MARK: INV-01 Time

    /// Erosion counts epochs, never a clock: the same arrangement gives the same report however often or late it is
    /// computed; a ridge that holds for one epoch is worn below its guard on the second; p epochs are a prefix of
    /// p + 1.
    func testErosionPainterTimeBoundary() throws {
        let one: Level = try Self.hand(guardHeight: 10, epochs: 1)
        let two: Level = try Self.hand(guardHeight: 10, epochs: 2)
        let short: Report = ErosionPainterErosion.report(one, arrangement: Self.lowered)
        let long: Report = ErosionPainterErosion.report(two, arrangement: Self.lowered)
        XCTAssertTrue(short.wins)
        XCTAssertEqual(short.epochs.count, 1)
        XCTAssertEqual(short.epochs[0].flow[0], [1, 1, 1, 0])
        XCTAssertEqual(short.epochs[0].eroded[0], [0, 0, 1, 0])
        XCTAssertEqual(short.epochs[0].exported, 1)
        XCTAssertEqual(short.finalHeights[0], [8, 9, 10, 10])
        XCTAssertEqual(short.ledger.ground, 157)
        XCTAssertEqual(short.ledger.reserve, 3)
        XCTAssertEqual(short.ledger.exported, 1)
        XCTAssertEqual(short.ledger.total, 161)
        XCTAssertEqual(long.failure, .ridge(epoch: 2, cell: Cell(column: 2, row: 0), height: 9, guardHeight: 10))
        XCTAssertEqual(long.epochs.count, 2)
        XCTAssertEqual(long.epochs[0], short.epochs[0])
        XCTAssertEqual(long.epochs[1].heights, short.finalHeights)
        // However often or late: a hundred recomputations, pauses and reads in between change nothing.
        var play: Play = try Self.playing(one)
        try play.apply(.lower(Cell(column: 1, row: 0)), expecting: play.fingerprint)
        let fingerprint: String = play.fingerprint
        for _ in 0..<100 {
            XCTAssertEqual(ErosionPainterErosion.report(one, arrangement: Self.lowered), short)
            try play.handle(.pause)
            try play.handle(.resume)
            XCTAssertEqual(play.fingerprint, fingerprint)
            XCTAssertEqual(play.report, short)
        }
        // The kernel sources read no clock and no random source.
        let core: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Core")
        let names: [String] = try FileManager.default.contentsOfDirectory(atPath: core.path).sorted()
        let forbidden: [String] = ["Da" + "te()", "Da" + "te.now", "CFAbsolute" + "Time", "Dispatch" + "Time",
                                   "Continuous" + "Clock", "Suspending" + "Clock", "CACurrent" + "MediaTime",
                                   "system" + "Uptime", "Time" + "Interval", "CADisplay" + "Link",
                                   "SystemRandom" + "NumberGenerator", ".rand" + "om("]
        var scanned: Int = 0
        for name in names where name.hasSuffix(".swift") {
            let text: String = try String(contentsOf: core.appendingPathComponent(name), encoding: .utf8)
            scanned += 1
            for token in forbidden {
                XCTAssertFalse(text.contains(token), "\(name) holds \(token)")
            }
        }
        XCTAssertGreaterThanOrEqual(scanned, 4)
        // Neighbouring inputs: an epoch count p and p + 1; p's run is the first p epochs of p + 1's.
        var random = SeededRandom(seed: Self.seed)
        var compared: Int = 0
        for fixture in Self.fixtures {
            let p: Int = random.int(1...31)
            guard let lower = try? Self.rebuilt(fixture.level, epochs: p),
                  let upper = try? Self.rebuilt(fixture.level, epochs: p + 1) else { continue }
            let a: Report = ErosionPainterErosion.report(lower, arrangement: fixture.winning)
            let b: Report = ErosionPainterErosion.report(upper, arrangement: fixture.winning)
            if Self.stoppedEarly(a) {
                XCTAssertEqual(b.failure, a.failure)
                XCTAssertEqual(b.epochs, a.epochs)
            } else {
                XCTAssertEqual(a.epochs.count, p)
                XCTAssertEqual(b.epochs.count, p + 1)
                XCTAssertEqual(Array(b.epochs.prefix(p)), a.epochs)
                XCTAssertEqual(b.epochs[p].heights, a.finalHeights)
            }
            XCTAssertEqual(a.ledger.total, b.ledger.total)
            XCTAssertEqual(ErosionPainterErosion.report(lower, arrangement: fixture.winning), a)
            compared += 1
        }
        XCTAssertGreaterThan(compared, 0)
    }

    // MARK: INV-02 Input budget

    /// The action that spends the last one is accepted, the next refused `budget`; the run is still accepted; stale and
    /// action refusals come first; a refusal changes nothing.
    func testErosionPainterInputbudgetBoundary() throws {
        let level: Level = try Self.hand(budget: 3)
        var play: Play = try Self.playing(level)
        let inner = Cell(column: 1, row: 1)
        let toggles: [Action] = [.raise(inner), .lower(inner), .raise(inner)]
        for (i, action) in toggles.enumerated() {
            try play.apply(action, expecting: play.fingerprint)
            XCTAssertEqual(play.actionsSpent, i + 1)
        }
        XCTAssertEqual(play.actionsLeft, 0)
        XCTAssertEqual(play.arrangement.edits, [Edit(cell: inner, delta: 1)])
        let before: Play = play
        XCTAssertEqual(Self.refusal { try play.apply(.lower(inner), expecting: play.fingerprint) }, .budget)
        XCTAssertTrue(Self.isAction(Self.refusal {
            try play.apply(.raise(Cell(column: 0, row: 0)), expecting: play.fingerprint)
        }))
        XCTAssertTrue(Self.isAction(Self.refusal {
            try play.apply(.lower(Cell(column: 4, row: 0)), expecting: play.fingerprint)
        }))
        XCTAssertEqual(Self.refusal { try play.apply(.lower(inner), expecting: Self.staleFingerprint) }, .stale)
        XCTAssertEqual(play, before)
        try play.apply(.run, expecting: play.fingerprint)
        XCTAssertEqual(play.actionsSpent, 3)
        XCTAssertEqual(play.stage, .failed)
        // The action limits: no reserve, the cloud count, a fixed cloud, a clear without a cloud.
        var limits: Play = try Self.playing(try Self.hand(budget: 8))
        try limits.apply(.raise(inner), expecting: limits.fingerprint)
        try limits.apply(.raise(Cell(column: 1, row: 0)), expecting: limits.fingerprint)
        let spent: Play = limits
        XCTAssertTrue(Self.isAction(Self.refusal { try limits.apply(.raise(inner), expecting: limits.fingerprint) }))
        try limits.apply(.rain(Cell(column: 3, row: 3)), expecting: limits.fingerprint)
        XCTAssertTrue(Self.isAction(Self.refusal {
            try limits.apply(.rain(Cell(column: 2, row: 2)), expecting: limits.fingerprint)
        }))
        XCTAssertTrue(Self.isAction(Self.refusal {
            try limits.apply(.rain(Cell(column: 2, row: 0)), expecting: limits.fingerprint)
        }))
        XCTAssertTrue(Self.isAction(Self.refusal {
            try limits.apply(.clearRain(Cell(column: 2, row: 2)), expecting: limits.fingerprint)
        }))
        XCTAssertEqual(limits.actionsSpent, spent.actionsSpent + 1)
        // Neighbouring inputs: budgets b − 1, b and b + 1; the k-th action is accepted exactly when k ≤ budget.
        var random = SeededRandom(seed: Self.seed)
        var checked: Int = 0
        for fixture in Self.fixtures {
            let b: Int = random.int(2...23)
            guard let pair = Self.toggles(fixture.level) else { continue }
            for budget in [b - 1, b, b + 1] {
                let probe: Level = try Self.rebuilt(fixture.level, budget: budget)
                var toggle: Play = try Self.playing(probe)
                for k in 1...(b + 1) {
                    let action: Action = pair[(k - 1) % 2]
                    let spent: Int = toggle.actionsSpent
                    let refused: Refusal? = Self.refusal { try toggle.apply(action, expecting: toggle.fingerprint) }
                    if k <= budget {
                        XCTAssertNil(refused)
                        XCTAssertEqual(toggle.actionsSpent, spent + 1)
                    } else {
                        XCTAssertEqual(refused, .budget)
                        XCTAssertEqual(toggle.actionsSpent, spent)
                    }
                }
                XCTAssertNil(Self.refusal { try toggle.apply(.run, expecting: toggle.fingerprint) })
            }
            checked += 1
        }
        XCTAssertGreaterThan(checked, 0)
    }

    // MARK: INV-03 Goal

    /// Won only when no basin floods, every ridge holds, the canyon drains and is deep enough: guard 9 wins, guard 10
    /// fails `ridge`; tolerances at the run's values win, one below fail; a start that would win is refused `level`.
    func testErosionPainterGoalBoundary() throws {
        let start: Report = ErosionPainterErosion.report(try Self.hand(), arrangement: try Self.hand().start)
        XCTAssertEqual(start.failure, .depth(cell: Cell(column: 1, row: 0), height: 10, target: 9, tolerance: 0))
        XCTAssertEqual(start.finalHeights[0], [8, 10, 10, 11])
        let won: Report = ErosionPainterErosion.report(try Self.hand(guardHeight: 9), arrangement: Self.lowered)
        XCTAssertTrue(won.wins)
        XCTAssertEqual(won.finalHeights[0], [8, 9, 9, 10])
        XCTAssertEqual(won.ledger.ground, 156)
        XCTAssertEqual(won.ledger.reserve, 3)
        XCTAssertEqual(won.ledger.exported, 2)
        let worn: Report = ErosionPainterErosion.report(try Self.hand(guardHeight: 10), arrangement: Self.lowered)
        XCTAssertEqual(worn.failure, .ridge(epoch: 2, cell: Cell(column: 2, row: 0), height: 9, guardHeight: 10))
        XCTAssertTrue(Self.isLevel(Self.refusal { _ = try Self.hand(depthTolerance: 1) }),
                      "a start within the depth tolerance already wins")
        // Neighbouring inputs: a guard at and one above the lowest ridge height; tolerances at and one below.
        var random = SeededRandom(seed: Self.seed)
        for fixture in Self.fixtures {
            let level: Level = fixture.level
            let winning: Play = try Self.winningPlay(fixture)
            XCTAssertEqual(winning.stage, .won)
            let report: Report = ErosionPainterErosion.report(level, arrangement: fixture.winning)
            XCTAssertTrue(report.wins)
            if !level.ridges.isEmpty {
                let r: Int = random.int(0...(level.ridges.count - 1))
                let ridge: Ridge = level.ridges[r]
                var lowest: Int = Int.max
                var lowestEpoch: Int = 0
                for epoch in report.epochs {
                    let h: Int = Self.after(epoch)[ridge.cell.row][ridge.cell.column]
                    if h < lowest {
                        lowest = h
                        lowestEpoch = epoch.index
                    }
                }
                if lowest + 1 <= level.ceiling {
                    var at: [Ridge] = level.ridges
                    at[r] = Ridge(cell: ridge.cell, guardHeight: lowest)
                    var above: [Ridge] = level.ridges
                    above[r] = Ridge(cell: ridge.cell, guardHeight: lowest + 1)
                    let held: Level = try Self.rebuilt(level, ridges: at)
                    XCTAssertTrue(ErosionPainterErosion.report(held, arrangement: fixture.winning).wins)
                    let broken: Level = try Self.rebuilt(level, ridges: above)
                    XCTAssertEqual(ErosionPainterErosion.report(broken, arrangement: fixture.winning).failure,
                                   .ridge(epoch: lowestEpoch, cell: ridge.cell, height: lowest,
                                          guardHeight: lowest + 1))
                }
            }
            var deepest: Int = 0
            var deepestCell: Cell? = nil
            for entry in level.canyon {
                let h: Int = report.finalHeights[entry.cell.row][entry.cell.column]
                if abs(h - entry.targetHeight) > deepest {
                    deepest = abs(h - entry.targetHeight)
                    deepestCell = entry.cell
                }
            }
            XCTAssertTrue(ErosionPainterErosion.report(try Self.rebuilt(level, depthTolerance: deepest),
                                                       arrangement: fixture.winning).wins)
            if let cell = deepestCell {
                let tight: Level = try Self.rebuilt(level, depthTolerance: deepest - 1)
                XCTAssertEqual(ErosionPainterErosion.report(tight, arrangement: fixture.winning).failure,
                               .depth(cell: cell, height: report.finalHeights[cell.row][cell.column],
                                      target: Self.canyonTarget(level, cell), tolerance: deepest - 1))
            }
            let missed: Int = Self.mismatches(report, level).count
            XCTAssertTrue(ErosionPainterErosion.report(try Self.rebuilt(level, drainageTolerance: missed),
                                                       arrangement: fixture.winning).wins)
            if missed >= 1 {
                let strict: Level = try Self.rebuilt(level, drainageTolerance: missed - 1)
                let r: Report = ErosionPainterErosion.report(strict, arrangement: fixture.winning)
                if case let .drainage(_, _, _, count, tolerance)? = r.failure {
                    XCTAssertEqual(count, missed)
                    XCTAssertEqual(tolerance, missed - 1)
                } else {
                    XCTFail("a drainage tolerance one below did not fail: \(String(describing: r.failure))")
                }
            }
            // Random arrangements: the verdict is exactly the rule.
            for _ in 0..<6 {
                let play: Play = try Self.randomTrace(level, &random, count: 12, run: false)
                let rule: Bool = Self.verdict(play.report, level)
                XCTAssertEqual(play.report.wins, rule)
                XCTAssertEqual(play.report.wins, play.report.failure == nil)
                var ran: Play = play
                try ran.apply(.run, expecting: ran.fingerprint)
                XCTAssertEqual(ran.stage, rule ? .won : .failed)
            }
        }
    }

    // MARK: INV-04 Repeatability

    /// Replaying the records reproduces every fingerprint and the outcome; a trace with a record removed or replayed on
    /// a level with another seed is refused.
    func testErosionPainterRepeatabilityBoundary() throws {
        var random = SeededRandom(seed: Self.seed)
        for fixture in Self.fixtures {
            let first: Play = try Self.winningPlay(fixture)
            let second: Play = try Self.winningPlay(fixture)
            XCTAssertEqual(first.records, second.records)
            XCTAssertEqual(first.fingerprint, second.fingerprint)
            let replayed: Play = try Play.replay(level: fixture.level, records: first.records)
            XCTAssertEqual(replayed, first)
            XCTAssertEqual(replayed.stage, .won)
            // Neighbouring inputs: a seeded trace, the same trace less one record, the same trace on seed + 1.
            let runs: Bool = random.int(0...1) == 1
            let traced: Play = try Self.randomTrace(fixture.level, &random, count: 20, run: runs)
            let again: Play = try Play.replay(level: fixture.level, records: traced.records)
            XCTAssertEqual(again, traced)
            for i in 0..<traced.records.count {
                XCTAssertEqual(again.records[i].next, traced.records[i].next)
            }
            if traced.records.count >= 2 {
                var shorter: [ErosionPainterRecord] = traced.records
                shorter.remove(at: random.int(0...(traced.records.count - 2)))
                let refused: Refusal? = Self.refusal { _ = try Play.replay(level: fixture.level, records: shorter) }
                XCTAssertTrue(Self.isMalformed(refused), "a trace less one record: \(String(describing: refused))")
            }
            let other: Level = try Self.rebuilt(fixture.level, seed: fixture.level.seed + 1)
            let foreign: Refusal? = Self.refusal { _ = try Play.replay(level: other, records: traced.records) }
            XCTAssertTrue(Self.isMalformed(foreign), "another seed: \(String(describing: foreign))")
        }
    }

    // MARK: INV-05 Undo

    /// Undo restores the exact previous fingerprint (from failed too); redo the later one; a won run is final; nothing
    /// is undone while paused or when there is nothing to undo.
    func testErosionPainterUndoBoundary() throws {
        var random = SeededRandom(seed: Self.seed)
        for fixture in Self.fixtures {
            var play: Play = try Self.playing(fixture.level)
            XCTAssertTrue(Self.isAction(Self.refusal { try play.undo() }))
            XCTAssertTrue(Self.isAction(Self.refusal { try play.redo() }))
            let start: String = play.fingerprint
            try play.apply(.run, expecting: start)
            XCTAssertEqual(play.stage, .failed)
            let failed: String = play.fingerprint
            try play.undo()
            XCTAssertEqual(play.fingerprint, start)
            XCTAssertEqual(play.stage, .playing)
            XCTAssertEqual(play.arrangement, fixture.level.start)
            try play.redo()
            XCTAssertEqual(play.fingerprint, failed)
            var won: Play = try Self.winningPlay(fixture)
            XCTAssertEqual(Self.refusal { try won.undo() }, .stage)
            var paused: Play = try Self.playing(fixture.level)
            try paused.apply(fixture.actions[0], expecting: paused.fingerprint)
            try paused.handle(.pause)
            XCTAssertEqual(Self.refusal { try paused.undo() }, .stage)
            // Neighbouring inputs: after every accepted random action (one step from the previous state), undo
            // restores the previous fingerprint and arrangement and redo the later one.
            var walk: Play = try Self.playing(fixture.level)
            for _ in 0..<16 {
                let before: String = walk.fingerprint
                let arrangement: Arrangement = walk.arrangement
                let action: Action = Self.randomAction(fixture.level, walk, &random)
                if Self.refusal({ try walk.apply(action, expecting: before) }) != nil {
                    XCTAssertEqual(walk.fingerprint, before)
                    continue
                }
                let after: String = walk.fingerprint
                XCTAssertNotEqual(after, before)
                var back: Play = walk
                try back.undo()
                XCTAssertEqual(back.fingerprint, before)
                XCTAssertEqual(back.arrangement, arrangement)
                try back.redo()
                XCTAssertEqual(back.fingerprint, after)
            }
        }
    }

    // MARK: INV-07 Failure honesty

    /// Every failure has a code, names its epoch, cell and values and has words; each is the first by the judge's
    /// order; no automatic solution: the play never changes the arrangement on its own.
    func testErosionPainterFailurehonestyBoundary() throws {
        let level: Level = try Self.hand()
        let corner = Cell(column: 3, row: 3)
        let wet = Arrangement(edits: Self.lowered.edits, clouds: [corner])
        let flood: Report = ErosionPainterErosion.report(level, arrangement: wet)
        XCTAssertEqual(flood.failure, .flood(epoch: 1, cell: corner, flow: 1))
        XCTAssertEqual(flood.basinWater, 1)
        Self.checkHonest(flood.failure!, level, flood)
        let guarded: Level = try Self.hand(guardHeight: 10)
        let worn: Report = ErosionPainterErosion.report(guarded, arrangement: Self.lowered)
        Self.checkHonest(worn.failure!, guarded, worn)
        let spill = Arrangement(edits: [Edit(cell: Cell(column: 1, row: 1), delta: -2)], clouds: [])
        let drained: Report = ErosionPainterErosion.report(level, arrangement: spill)
        XCTAssertEqual(drained.failure, .drainage(cell: Cell(column: 1, row: 0), drain: .toward(.south),
                                                  target: .west, mismatches: 1, tolerance: 0))
        Self.checkHonest(drained.failure!, level, drained)
        let shallow: Report = ErosionPainterErosion.report(level, arrangement: level.start)
        Self.checkHonest(shallow.failure!, level, shallow)
        // The play reports the judge's failure and changes nothing on its own.
        var play: Play = try Self.playing(try Self.hand(budget: 8))
        try play.apply(.lower(Cell(column: 1, row: 0)), expecting: play.fingerprint)
        try play.apply(.rain(corner), expecting: play.fingerprint)
        let arrangement: Arrangement = play.arrangement
        XCTAssertEqual(arrangement, wet)
        try play.apply(.run, expecting: play.fingerprint)
        XCTAssertEqual(play.failure, flood.failure)
        XCTAssertEqual(play.arrangement, arrangement)
        XCTAssertEqual(play.actionsSpent, 2)
        try play.handle(.showResult)
        XCTAssertEqual(play.arrangement, arrangement)
        // Neighbouring inputs: a guard one above the lowest ridge height, a depth tolerance one below, random traces.
        var random = SeededRandom(seed: Self.seed)
        for fixture in Self.fixtures {
            let fixed: Level = fixture.level
            let report: Report = ErosionPainterErosion.report(fixed, arrangement: fixture.winning)
            for r in 0..<fixed.ridges.count {
                var lowest: Int = Int.max
                for epoch in report.epochs {
                    lowest = min(lowest, Self.after(epoch)[fixed.ridges[r].cell.row][fixed.ridges[r].cell.column])
                }
                if lowest + 1 > fixed.ceiling { continue }
                var raised: [Ridge] = fixed.ridges
                raised[r] = Ridge(cell: fixed.ridges[r].cell, guardHeight: lowest + 1)
                let probe: Level = try Self.rebuilt(fixed, ridges: raised)
                let broken: Report = ErosionPainterErosion.report(probe, arrangement: fixture.winning)
                Self.checkHonest(broken.failure!, probe, broken)
                break
            }
            var deepest: Int = 0
            for entry in fixed.canyon {
                deepest = max(deepest, abs(report.finalHeights[entry.cell.row][entry.cell.column] - entry.targetHeight))
            }
            if deepest >= 1 {
                let tight: Level = try Self.rebuilt(fixed, depthTolerance: deepest - 1)
                let shallowRun: Report = ErosionPainterErosion.report(tight, arrangement: fixture.winning)
                Self.checkHonest(shallowRun.failure!, tight, shallowRun)
            }
            for _ in 0..<4 {
                let traced: Play = try Self.randomTrace(fixed, &random, count: 10, run: true)
                if let failure = traced.failure {
                    XCTAssertEqual(traced.stage, .failed)
                    XCTAssertEqual(failure, traced.report.failure)
                    Self.checkHonest(failure, fixed, traced.report)
                } else {
                    XCTAssertEqual(traced.stage, .won)
                }
                XCTAssertEqual(ErosionPainterErosion.report(fixed, arrangement: traced.arrangement), traced.report)
            }
        }
    }

    // MARK: INV-08 Stability

    /// Every report value is bounded and exact on the widest level (16 × 16, 32 epochs, rain 8, k 4, q 8, 14 rain
    /// cells); one edit one unit either way moves exactly one start height by one and keeps the ledger.
    func testErosionPainterStabilityBoundary() throws {
        var heights: [[Int]] = []
        for row in 0..<16 {
            var line: [Int] = []
            for column in 0..<16 { line.append(29 + column + row) }
            heights.append(line)
        }
        var fixedRain: [Cell] = []
        for column in 1...8 { fixedRain.append(Cell(column: column, row: 1)) }
        var editable: [Cell] = []
        for column in 0..<16 { editable.append(Cell(column: column, row: 3)) }
        // The corner (15, 15) takes no water, so it stays 59 against its target 60 and the run fails `depth` after
        // all 32 epochs; no basin pit or ridge can fail first.
        let canyon: [ErosionPainterCanyonCell] = [
            ErosionPainterCanyonCell(cell: Cell(column: 15, row: 15), drain: .north, targetHeight: 60)
        ]
        let extreme = try Level(id: "extreme", seed: 9, difficulty: 5, width: 16, height: 16, heights: heights,
                                floor: 0, ceiling: 60, outlets: [Cell(column: 0, row: 0)],
                                ridges: [Ridge(cell: Cell(column: 15, row: 0), guardHeight: 0)],
                                basin: [Cell(column: 14, row: 15)], canyon: canyon, drainageTolerance: 2,
                                depthTolerance: 0, editable: editable, reserve: 64, maxClouds: 6,
                                fixedRain: fixedRain, rainAmount: 8, erosionRate: 4, capacity: 8, epochs: 32,
                                budget: 24, tutorial: false)
        var clouds: [Cell] = []
        for column in 1...6 { clouds.append(Cell(column: column, row: 2)) }
        let edits: [Edit] = [Edit(cell: Cell(column: 1, row: 3), delta: 6), Edit(cell: Cell(column: 2, row: 3),
                             delta: -9), Edit(cell: Cell(column: 9, row: 3), delta: 19)]
        let stormy = Arrangement(edits: edits, clouds: clouds)
        let stormyReport: Report = ErosionPainterErosion.report(extreme, arrangement: stormy)
        Self.checkBounded(stormyReport, extreme, stormy)
        XCTAssertEqual(stormyReport.epochs.count, 32)
        XCTAssertEqual(stormyReport.failure, .depth(cell: Cell(column: 15, row: 15), height: 59, target: 60,
                                                    tolerance: 0))
        let dry: Report = ErosionPainterErosion.report(extreme, arrangement: extreme.start)
        Self.checkBounded(dry, extreme, extreme.start)
        XCTAssertEqual(dry.epochs.count, 32)
        let hand: Level = try Self.hand()
        Self.checkBounded(ErosionPainterErosion.report(hand, arrangement: Self.lowered), hand, Self.lowered)
        let wet = Arrangement(edits: Self.lowered.edits, clouds: [Cell(column: 3, row: 3)])
        Self.checkBounded(ErosionPainterErosion.report(hand, arrangement: wet), hand, wet)
        // Neighbouring inputs: seeded arrangements, and one edit one unit either way.
        var random = SeededRandom(seed: Self.seed)
        var nudged: Int = 0
        for fixture in Self.fixtures {
            let level: Level = fixture.level
            let base: Report = ErosionPainterErosion.report(level, arrangement: fixture.winning)
            Self.checkBounded(base, level, fixture.winning)
            for _ in 0..<4 {
                let play: Play = try Self.randomTrace(level, &random, count: 14, run: false)
                Self.checkBounded(play.report, level, play.arrangement)
            }
            let rules = ErosionPainterPuzzle(level: level)
            let from = ErosionPainterPuzzle.Position(arrangement: fixture.winning, actionsSpent: 0)
            if level.editable.isEmpty { continue }
            let cell: Cell = level.editable[random.int(0...(level.editable.count - 1))]
            let candidates: [Action] = [.raise(cell), .lower(cell)]
            for action in candidates {
                guard let next = rules.apply(action, to: from) else { continue }
                let shifted: Report = ErosionPainterErosion.report(level, arrangement: next.arrangement)
                Self.checkBounded(shifted, level, next.arrangement)
                XCTAssertEqual(shifted.ledger.total, base.ledger.total)
                XCTAssertEqual(abs(shifted.ledger.reserve - base.ledger.reserve), 1)
                var changed: Int = 0
                for row in 0..<level.height {
                    for column in 0..<level.width {
                        let d: Int = shifted.startHeights[row][column] - base.startHeights[row][column]
                        if d != 0 {
                            changed += 1
                            XCTAssertEqual(abs(d), 1)
                            XCTAssertEqual(Cell(column: column, row: row), cell)
                        }
                    }
                }
                XCTAssertEqual(changed, 1)
                nudged += 1
            }
        }
        XCTAssertGreaterThan(nudged, 0)
    }

    // MARK: INV-09 Save

    /// A stored level round-trips byte for byte; a truncated or edited form is refused, never partly accepted; a
    /// stored record trace replays to the same play.
    func testErosionPainterSaveBoundary() throws {
        var random = SeededRandom(seed: Self.seed)
        for (f, fixture) in Self.fixtures.enumerated() {
            let level: Level = fixture.level
            let data: Data = level.encoded()
            let decoded: Level = try Level.decode(data)
            XCTAssertEqual(decoded, level)
            XCTAssertEqual(decoded.encoded(), data)
            let viaCodable: Level = try JSONDecoder().decode(Level.self, from: try JSONEncoder().encode(level))
            XCTAssertEqual(viaCodable, level)
            let text: String = String(decoding: data, as: UTF8.self)
            let newer: String = text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2")
            XCTAssertEqual(Self.refusal { _ = try Level.decode(Data(newer.utf8)) }, .newerSchema(2))
            let budgetKey: String = "\"budget\":\(level.budget)"
            let edited: String = text.replacingOccurrences(of: budgetKey, with: "\"budget\":\(level.budget % 24 + 1)")
            XCTAssertTrue(Self.isMalformed(Self.refusal { _ = try Level.decode(Data(edited.utf8)) }))
            // Neighbouring inputs: every truncation (a sample on the later fixtures); one-byte edits (a bit flipped).
            let bytes: [UInt8] = Array(data)
            if f < 6 {
                for length in 0..<bytes.count {
                    XCTAssertNotNil(Self.refusal { _ = try Level.decode(Data(bytes[0..<length])) }, "length \(length)")
                }
                for _ in 0..<80 {
                    var flipped: [UInt8] = bytes
                    let position: Int = random.int(0...(bytes.count - 1))
                    flipped[position] ^= 0x01
                    XCTAssertNotNil(Self.refusal { _ = try Level.decode(Data(flipped)) }, "byte \(position)")
                }
            } else {
                for _ in 0..<200 {
                    let length: Int = random.int(0...(bytes.count - 1))
                    XCTAssertNotNil(Self.refusal { _ = try Level.decode(Data(bytes[0..<length])) }, "length \(length)")
                }
            }
            // A stored record trace replays to the same play; a truncated stored trace is unreadable.
            let play: Play = try Self.winningPlay(fixture)
            let stored: Data = try JSONEncoder().encode(play.records)
            let records: [ErosionPainterRecord] = try JSONDecoder().decode([ErosionPainterRecord].self, from: stored)
            XCTAssertEqual(try Play.replay(level: decoded, records: records), play)
            let cut: Data = stored.prefix(stored.count / 2)
            XCTAssertThrowsError(try JSONDecoder().decode([ErosionPainterRecord].self, from: cut))
        }
    }

    // MARK: INV-10 Renderer purity

    /// The report depends only on the level's rules and the arrangement: reading words or descriptions changes
    /// nothing; two reports of the same input are equal; id, seed, difficulty, budget and tutorial never change it.
    func testErosionPainterRendererpurityBoundary() throws {
        var random = SeededRandom(seed: Self.seed)
        for fixture in Self.fixtures {
            let level: Level = fixture.level
            var play: Play = try Self.playing(level)
            for action in fixture.actions.dropLast() { try play.apply(action, expecting: play.fingerprint) }
            let fingerprint: String = play.fingerprint
            let report: Report = play.report
            var spoken: Int = 0
            for row in 0..<level.height {
                for column in 0..<level.width {
                    spoken += level.cellDescription(Cell(column: column, row: row), arrangement: play.arrangement,
                                                    report: report).count
                }
            }
            if let failure = report.failure { spoken += level.failureDescription(failure).count }
            spoken += level.ledgerDescription(report.ledger).count
            spoken += level.progressDescription(report: report, actionsLeft: play.actionsLeft).count
            XCTAssertGreaterThan(spoken, 0)
            XCTAssertEqual(play.fingerprint, fingerprint)
            XCTAssertEqual(play.report, report)
            XCTAssertEqual(ErosionPainterErosion.report(level, arrangement: play.arrangement), report)
            XCTAssertEqual(ErosionPainterErosion.report(level, arrangement: play.arrangement),
                           ErosionPainterErosion.report(level, arrangement: play.arrangement))
            // A play is a value: changing a copy leaves the original as it was.
            var copy: Play = play
            try copy.apply(.run, expecting: copy.fingerprint)
            XCTAssertEqual(play.fingerprint, fingerprint)
            XCTAssertEqual(play.stage, .playing)
            // Neighbouring inputs: the seed one step on, another id, difficulty, action budget and tutorial.
            let step: UInt64 = UInt64(random.int(1...1_000))
            let relabelled: Level = try Self.rebuilt(level, id: "renamed-\(step)", seed: level.seed &+ step,
                                                     difficulty: level.difficulty % 5 + 1,
                                                     budget: level.budget % 24 + 1, tutorial: !level.tutorial)
            XCTAssertNotEqual(relabelled.fingerprint, level.fingerprint)
            XCTAssertEqual(ErosionPainterErosion.report(relabelled, arrangement: fixture.winning),
                           ErosionPainterErosion.report(level, arrangement: fixture.winning))
            let neighbour: Level = try Self.rebuilt(level, seed: level.seed + 1)
            XCTAssertEqual(ErosionPainterErosion.report(neighbour, arrangement: play.arrangement), report)
        }
    }
}
