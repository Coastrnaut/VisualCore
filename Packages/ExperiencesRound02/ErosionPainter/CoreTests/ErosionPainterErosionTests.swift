// ErosionPainterErosionTests — feature 521 (R02-G23-01) T-R02G2301-003 (FR-R02G2301-003, 004, 005, 006, 015;
// SC-R02G2301-003, 004). An independent reimplementation of the erosion law, written from the specification's
// clarifications (Q1 … Q5) and data-model.md ("The law of one epoch", judging) only: drains from the heights at the
// epoch's start (greatest strict drop, ties to the lower direction N, E, S, W; an outlet drains off the land; no
// strictly lower neighbour is a pit); cells processed in descending height, ties ascending (row, column); flow = own
// rain plus the donors' flow; capacity Q = q · F; cut limit u = h − h(receiver), h − floor at an outlet, 0 at a pit; a
// load over capacity deposits the excess and erodes nothing, otherwise e = min(k · F, Q − L, u); a pit keeps its whole
// load; the load goes on to the receiver or is exported at an outlet; the changes are applied together at the epoch's
// end; judging `flood` after routing (a basin pit with water, first in (row, column)), `ridge` after the changes (first
// in (row, column)), then after the last epoch `drainage` (mismatches on the final heights above t_d, first mismatching
// cell in canyon order) and `depth` (|h − target| > t_h, first in canyon order). Heights are plain [[Int]] and drains a
// private Int code (0 … 3 toward, 100 + i outlet i, −1 pit). Compared with the kernel on 500 seeded runs (fixtures of
// the feature with their winning arrangements, random valid arrangements on them and random variations of their
// numbers): every epoch's heights, processing order, drains, flow, eroded, deposited and exported values, the final
// heights and drains, the ledger, the basin water and the failure/outcome equal, and the ledger total (Σ heights +
// reserve left + exported) equals the level's Σ start heights + reserve after the edits and after every epoch. Hand
// cases: a ridge one unit either side of its guard, a canyon depth one unit either side of its tolerance, a drainage
// mismatch count one either side of its tolerance, a basin cell one unit either side of becoming a pit, equal drops
// broken by direction, flat ground a pit, an outlet exporting, a load at capacity (a load above capacity cannot arise,
// see the test) and a pit keeping its load, the cut limit stopping at the receiver's height and the floor clamp at an
// outlet. Explicit types, plain loops; each test well under 10 s.
import Foundation
import XCTest
import VisualCoreSimulation
@testable import ErosionPainterCore

/// Shorthand for a cell.
private typealias Cell = ErosionPainterCell

/// The Int drain code of the reference: 0 … 3 toward a direction, `outletBase + i` outlet i, `pitCode` a pit.
private let outletBase: Int = 100
/// The pit drain code.
private let pitCode: Int = -1

/// One epoch of the independent reference.
private struct ReferenceEpoch: Equatable {
    /// The heights at the epoch's start, [row][column].
    var heights: [[Int]] = []
    /// The processing order as [column, row] pairs.
    var order: [[Int]] = []
    /// The drain codes, [row][column].
    var drains: [[Int]] = []
    /// The flow, [row][column].
    var flow: [[Int]] = []
    /// The ground eroded, [row][column].
    var eroded: [[Int]] = []
    /// The ground deposited, [row][column].
    var deposited: [[Int]] = []
    /// The ground exported at the outlets this epoch.
    var exported: Int = 0
}

/// The result of the independent reference.
private struct ReferenceRun {
    /// The arrangement applied, before rain.
    var startHeights: [[Int]] = []
    /// The epochs run.
    var epochs: [ReferenceEpoch] = []
    /// The heights after the last epoch run.
    var finalHeights: [[Int]] = []
    /// The drain codes on the final heights.
    var finalDrains: [[Int]] = []
    /// The reserve left by the arrangement.
    var reserveLeft: Int = 0
    /// The ground exported over all epochs run.
    var exportedTotal: Int = 0
    /// The flow into basin pits at the failing or last epoch.
    var basinWater: Int = 0
    /// The failure in words, or nil when won.
    var failure: String?
    /// How often a load above capacity occurred (provably never; checked).
    var overCapacity: Int = 0
    /// Ledger violations found inside the reference (empty when exact).
    var ledgerErrors: [String] = []
}

/// The independent reference of the erosion law, written from the clarifications and data-model.md only.
private enum ErosionReference {
    /// Whether a flooding epoch still applies its erosion and deposition. The law judges `flood` after routing (steps
    /// 1–2) and the run stops at a failure, so the flooding epoch is recorded with its routing and no changes.
    static let floodAppliesEpochChanges: Bool = false

    /// Column change per direction N, E, S, W.
    static let dc: [Int] = [0, 1, 0, -1]
    /// Row change per direction N, E, S, W.
    static let dr: [Int] = [-1, 0, 1, 0]

    /// A grid of `value`.
    static func grid(_ width: Int, _ height: Int, _ value: Int) -> [[Int]] {
        var out: [[Int]] = []
        for _ in 0..<height { out.append([Int](repeating: value, count: width)) }
        return out
    }

    /// The sum of a grid.
    static func sum(_ g: [[Int]]) -> Int {
        var total: Int = 0
        for row in g { for v in row { total += v } }
        return total
    }

    /// The drain codes of `h` with the outlets as [column, row] pairs.
    static func drains(_ h: [[Int]], outlets: [[Int]]) -> [[Int]] {
        let height: Int = h.count
        let width: Int = height > 0 ? h[0].count : 0
        var out: [[Int]] = grid(width, height, pitCode)
        for row in 0..<height {
            for column in 0..<width {
                var outletIndex: Int = -1
                for i in 0..<outlets.count where outlets[i][0] == column && outlets[i][1] == row { outletIndex = i }
                if outletIndex >= 0 {
                    out[row][column] = outletBase + outletIndex
                    continue
                }
                var best: Int = 0
                var code: Int = pitCode
                for d in 0..<4 {
                    let c: Int = column + dc[d]
                    let r: Int = row + dr[d]
                    if c < 0 || r < 0 || c >= width || r >= height { continue }
                    let drop: Int = h[row][column] - h[r][c]
                    if drop > best {
                        best = drop
                        code = d
                    }
                }
                out[row][column] = code
            }
        }
        return out
    }

    /// The processing order of `h` as [column, row]: descending height, ties ascending (row, column).
    static func order(_ h: [[Int]]) -> [[Int]] {
        var cells: [[Int]] = []
        for row in 0..<h.count { for column in 0..<h[row].count { cells.append([h[row][column], row, column]) } }
        let before: ([Int], [Int]) -> Bool = { (a: [Int], b: [Int]) -> Bool in
            if a[0] != b[0] { return a[0] > b[0] }
            if a[1] != b[1] { return a[1] < b[1] }
            return a[2] < b[2]
        }
        cells.sort(by: before)
        var out: [[Int]] = []
        for item in cells { out.append([item[2], item[1]]) }
        return out
    }

    /// The pairs [column, row] of `cells`.
    static func pairs(_ cells: [Cell]) -> [[Int]] {
        var out: [[Int]] = []
        for cell in cells { out.append([cell.column, cell.row]) }
        return out
    }

    /// `pairs` sorted ascending by (row, column).
    static func rowMajor(_ pairs: [[Int]]) -> [[Int]] {
        let before: ([Int], [Int]) -> Bool = { (a: [Int], b: [Int]) -> Bool in
            if a[1] != b[1] { return a[1] < b[1] }
            return a[0] < b[0]
        }
        return pairs.sorted(by: before)
    }

    /// Runs the level with the arrangement.
    static func run(_ level: ErosionPainterLevel, _ arrangement: ErosionPainterArrangement) -> ReferenceRun {
        var result = ReferenceRun()
        let width: Int = level.width
        let height: Int = level.height
        let floor: Int = level.floor
        let outlets: [[Int]] = pairs(level.outlets)
        let a: Int = level.rainAmount
        let k: Int = level.erosionRate
        let q: Int = level.capacity
        var h: [[Int]] = level.heights
        var reserve: Int = level.reserve
        for edit in arrangement.edits {
            h[edit.cell.row][edit.cell.column] += edit.delta
            reserve -= edit.delta
        }
        result.startHeights = h
        result.reserveLeft = reserve
        let total: Int = sum(level.heights) + level.reserve
        if sum(h) + reserve != total { result.ledgerErrors.append("edits change the ledger") }
        var rain: [[Int]] = grid(width, height, 0)
        for cell in level.fixedRain { rain[cell.row][cell.column] = a }
        for cell in arrangement.clouds { rain[cell.row][cell.column] = a }
        let basin: [[Int]] = rowMajor(pairs(level.basin))
        var ridges: [[Int]] = []
        for ridge in level.ridges { ridges.append([ridge.cell.column, ridge.cell.row, ridge.guardHeight]) }
        let ridgeBefore: ([Int], [Int]) -> Bool = { (x: [Int], y: [Int]) -> Bool in
            if x[1] != y[1] { return x[1] < y[1] }
            return x[0] < y[0]
        }
        ridges.sort(by: ridgeBefore)
        var exportedTotal: Int = 0
        var failure: String?
        for epoch in 1...level.epochs {
            var record = ReferenceEpoch()
            record.heights = h
            record.drains = drains(h, outlets: outlets)
            record.order = order(h)
            var flow: [[Int]] = rain
            var load: [[Int]] = grid(width, height, 0)
            var eroded: [[Int]] = grid(width, height, 0)
            var deposited: [[Int]] = grid(width, height, 0)
            var exported: Int = 0
            for pair in record.order {
                let column: Int = pair[0]
                let row: Int = pair[1]
                let code: Int = record.drains[row][column]
                let f: Int = flow[row][column]
                let l: Int = load[row][column]
                let capacity: Int = q * f
                if code == pitCode {
                    deposited[row][column] = l
                    continue
                }
                var e: Int = 0
                var d: Int = 0
                var cut: Int = 0
                var rc: Int = -1
                var rr: Int = -1
                if code >= outletBase {
                    cut = h[row][column] - floor
                } else {
                    rc = column + dc[code]
                    rr = row + dr[code]
                    cut = h[row][column] - h[rr][rc]
                }
                if l > capacity {
                    d = l - capacity
                    result.overCapacity += 1
                } else {
                    e = min(k * f, capacity - l, cut)
                    e = max(0, min(e, h[row][column] - floor))
                }
                eroded[row][column] = e
                deposited[row][column] = d
                let out: Int = l - d + e
                if code >= outletBase {
                    exported += out
                } else {
                    flow[rr][rc] += f
                    load[rr][rc] += out
                }
            }
            record.flow = flow
            var water: Int = 0
            var flooded: [Int]?
            for pair in basin {
                let column: Int = pair[0]
                let row: Int = pair[1]
                if record.drains[row][column] == pitCode && flow[row][column] > 0 {
                    water += flow[row][column]
                    if flooded == nil { flooded = [column, row, flow[row][column]] }
                }
            }
            result.basinWater = water
            if let f = flooded {
                if floodAppliesEpochChanges {
                    record.eroded = eroded
                    record.deposited = deposited
                    record.exported = exported
                    h = apply(h, eroded, deposited)
                    exportedTotal += exported
                } else {
                    record.eroded = grid(width, height, 0)
                    record.deposited = grid(width, height, 0)
                    record.exported = 0
                }
                result.epochs.append(record)
                failure = "flood epoch \(epoch) cell (\(f[0]), \(f[1])) flow \(f[2])"
                break
            }
            record.eroded = eroded
            record.deposited = deposited
            record.exported = exported
            h = apply(h, eroded, deposited)
            exportedTotal += exported
            result.epochs.append(record)
            if sum(h) + reserve + exportedTotal != total { result.ledgerErrors.append("epoch \(epoch)") }
            for ridge in ridges where failure == nil {
                let value: Int = h[ridge[1]][ridge[0]]
                if value < ridge[2] {
                    failure = "ridge epoch \(epoch) cell (\(ridge[0]), \(ridge[1])) height \(value) guard \(ridge[2])"
                }
            }
            if failure != nil { break }
        }
        result.finalHeights = h
        result.finalDrains = drains(h, outlets: outlets)
        result.exportedTotal = exportedTotal
        if failure == nil {
            var mismatches: Int = 0
            var first: String?
            for canyon in level.canyon {
                let actual: Int = result.finalDrains[canyon.cell.row][canyon.cell.column]
                let target: Int = canyon.drain.rawValue
                if actual != target {
                    mismatches += 1
                    if first == nil {
                        first = "cell (\(canyon.cell.column), \(canyon.cell.row)) drain \(actual) target \(target)"
                    }
                }
            }
            if mismatches > level.drainageTolerance, let f = first {
                failure = "drainage \(f) mismatches \(mismatches) tolerance \(level.drainageTolerance)"
            }
        }
        if failure == nil {
            for canyon in level.canyon where failure == nil {
                let value: Int = h[canyon.cell.row][canyon.cell.column]
                if abs(value - canyon.targetHeight) > level.depthTolerance {
                    failure = "depth cell (\(canyon.cell.column), \(canyon.cell.row)) height \(value) target "
                        + "\(canyon.targetHeight) tolerance \(level.depthTolerance)"
                }
            }
        }
        result.failure = failure
        return result
    }

    /// `h − eroded + deposited`.
    static func apply(_ h: [[Int]], _ eroded: [[Int]], _ deposited: [[Int]]) -> [[Int]] {
        var out: [[Int]] = h
        for row in 0..<h.count {
            for column in 0..<h[row].count {
                out[row][column] = h[row][column] - eroded[row][column] + deposited[row][column]
            }
        }
        return out
    }
}

final class ErosionPainterErosionTests: XCTestCase {
    /// The switch cell of the hand levels: a canyon cell targeting east that is a pit until raised by one.
    static let switchCell = ErosionPainterCell(column: 0, row: 3)
    /// The cloud of the hand levels: the head of the channel.
    static let headCell = ErosionPainterCell(column: 0, row: 1)
    /// The outlet of the hand levels.
    static let outletCell = ErosionPainterCell(column: 5, row: 1)

    // MARK: Conversions

    /// The reference drain code of a kernel drain.
    private static func code(_ drain: ErosionPainterDrain) -> Int {
        switch drain {
        case .toward(let direction): return direction.rawValue
        case .outlet(let index): return outletBase + index
        case .pit: return pitCode
        }
    }

    /// The reference drain codes of a kernel drain grid.
    private static func codes(_ drains: [[ErosionPainterDrain]]) -> [[Int]] {
        var out: [[Int]] = []
        for row in drains {
            var line: [Int] = []
            for drain in row { line.append(code(drain)) }
            out.append(line)
        }
        return out
    }

    /// The reference words of a kernel failure.
    private static func words(_ failure: ErosionPainterFailure?) -> String? {
        guard let failure = failure else { return nil }
        switch failure {
        case .flood(let epoch, let cell, let flow):
            return "flood epoch \(epoch) cell (\(cell.column), \(cell.row)) flow \(flow)"
        case .ridge(let epoch, let cell, let height, let guardHeight):
            return "ridge epoch \(epoch) cell (\(cell.column), \(cell.row)) height \(height) guard \(guardHeight)"
        case .drainage(let cell, let drain, let target, let mismatches, let tolerance):
            return "drainage cell (\(cell.column), \(cell.row)) drain \(code(drain)) target \(target.rawValue) "
                + "mismatches \(mismatches) tolerance \(tolerance)"
        case .depth(let cell, let height, let target, let tolerance):
            return "depth cell (\(cell.column), \(cell.row)) height \(height) target \(target) tolerance \(tolerance)"
        }
    }

    /// The differences between the kernel's report and the reference run, in words (empty when equal), including the
    /// ledger checks on the kernel's own numbers after the edits and after every epoch.
    private static func differences(_ level: ErosionPainterLevel, _ arrangement: ErosionPainterArrangement,
                                    _ report: ErosionPainterReport, _ ref: ReferenceRun) -> [String] {
        var out: [String] = []
        if report.startHeights != ref.startHeights { out.append("start heights") }
        if report.epochs.count != ref.epochs.count {
            out.append("epoch count \(report.epochs.count) vs \(ref.epochs.count)")
        } else {
            for i in 0..<report.epochs.count {
                let a: ErosionPainterEpoch = report.epochs[i]
                let b: ReferenceEpoch = ref.epochs[i]
                if a.index != i + 1 { out.append("epoch \(i + 1) index \(a.index)") }
                if a.heights != b.heights { out.append("epoch \(i + 1) heights") }
                if codes(a.drains) != b.drains { out.append("epoch \(i + 1) drains") }
                if a.flow != b.flow { out.append("epoch \(i + 1) flow") }
                if a.eroded != b.eroded { out.append("epoch \(i + 1) eroded") }
                if a.deposited != b.deposited { out.append("epoch \(i + 1) deposited") }
                if a.exported != b.exported { out.append("epoch \(i + 1) exported \(a.exported) vs \(b.exported)") }
                let kernelOrder: [[Int]] = ErosionReference.pairs(ErosionPainterErosion.order(b.heights))
                if kernelOrder != b.order { out.append("epoch \(i + 1) order") }
                if codes(ErosionPainterErosion.drains(b.heights, level: level)) != b.drains {
                    out.append("epoch \(i + 1) drains()")
                }
            }
        }
        if report.finalHeights != ref.finalHeights { out.append("final heights") }
        if codes(report.finalDrains) != ref.finalDrains { out.append("final drains") }
        if report.basinWater != ref.basinWater { out.append("basin water \(report.basinWater) vs \(ref.basinWater)") }
        let kernelFailure: String? = words(report.failure)
        if kernelFailure != ref.failure {
            out.append("failure \(kernelFailure ?? "won") vs \(ref.failure ?? "won")")
        }
        if report.wins != (ref.failure == nil) { out.append("wins") }
        // The ledger: the kernel's numbers, and the conservation after the edits and every epoch.
        let total: Int = ErosionReference.sum(level.heights) + level.reserve
        if report.ledger.ground != ErosionReference.sum(report.finalHeights) { out.append("ledger ground") }
        if report.ledger.reserve != ref.reserveLeft { out.append("ledger reserve") }
        if report.ledger.reserve != level.reserveLeft(with: arrangement) { out.append("reserveLeft(with:)") }
        if report.ledger.exported != ref.exportedTotal { out.append("ledger exported") }
        if report.ledger.total != total { out.append("ledger total \(report.ledger.total) vs \(total)") }
        if ErosionReference.sum(report.startHeights) + report.ledger.reserve != total { out.append("edit ledger") }
        if level.heights(with: arrangement) != ref.startHeights { out.append("heights(with:)") }
        var exportedSoFar: Int = 0
        for i in 0..<report.epochs.count {
            let ground: Int = ErosionReference.sum(report.epochs[i].heights)
            if ground + report.ledger.reserve + exportedSoFar != total { out.append("ledger before epoch \(i + 1)") }
            exportedSoFar += report.epochs[i].exported
        }
        if ErosionReference.sum(report.finalHeights) + report.ledger.reserve + exportedSoFar != total {
            out.append("ledger after the last epoch")
        }
        if exportedSoFar != report.ledger.exported { out.append("Σ epoch exported vs ledger") }
        if !ref.ledgerErrors.isEmpty { out.append("reference ledger: " + ref.ledgerErrors.joined(separator: ", ")) }
        return out
    }

    /// Asserts that the kernel equals the reference on `level` with `arrangement`.
    private func assertMatchesReference(_ level: ErosionPainterLevel, _ arrangement: ErosionPainterArrangement,
                                        file: StaticString = #filePath, line: UInt = #line) {
        let report: ErosionPainterReport = ErosionPainterErosion.report(level, arrangement: arrangement)
        let ref: ReferenceRun = ErosionReference.run(level, arrangement)
        XCTAssertEqual(Self.differences(level, arrangement, report, ref), [], "kernel and reference disagree",
                       file: file, line: line)
    }

    // MARK: Seeded inputs

    /// A random valid arrangement on `level`: 0 … 6 edits on distinct editable cells (delta −3 … 3, within floor and
    /// ceiling, the reserve never negative) and 0 … maxClouds clouds on distinct non-outlet cells without fixed rain.
    static func randomArrangement(_ level: ErosionPainterLevel,
                                  _ random: inout SeededRandom) -> ErosionPainterArrangement {
        var edits: [ErosionPainterEdit] = []
        var used: Set<ErosionPainterCell> = []
        var reserve: Int = level.reserve
        if !level.editable.isEmpty {
            let wanted: Int = random.int(0...min(6, level.editable.count))
            var tries: Int = 0
            while edits.count < wanted && tries < 64 {
                tries += 1
                let cell: ErosionPainterCell = level.editable[random.int(0...(level.editable.count - 1))]
                if used.contains(cell) { continue }
                let start: Int = level.heights[cell.row][cell.column]
                var delta: Int = random.int(-3...3)
                delta = max(level.floor - start, min(level.ceiling - start, delta))
                if delta > reserve { delta = reserve }
                if delta == 0 { continue }
                used.insert(cell)
                reserve -= delta
                edits.append(ErosionPainterEdit(cell: cell, delta: delta))
            }
        }
        let editBefore: (ErosionPainterEdit, ErosionPainterEdit) -> Bool = {
            (x: ErosionPainterEdit, y: ErosionPainterEdit) -> Bool in
            if x.cell.row != y.cell.row { return x.cell.row < y.cell.row }
            return x.cell.column < y.cell.column
        }
        edits.sort(by: editBefore)
        var clouds: [ErosionPainterCell] = []
        let cloudCount: Int = random.int(0...level.maxClouds)
        var tries: Int = 0
        while clouds.count < cloudCount && tries < 64 {
            tries += 1
            let cell = ErosionPainterCell(column: random.int(0...(level.width - 1)),
                                          row: random.int(0...(level.height - 1)))
            if level.outlets.contains(cell) || level.fixedRain.contains(cell) || clouds.contains(cell) { continue }
            clouds.append(cell)
        }
        let cellBefore: (ErosionPainterCell, ErosionPainterCell) -> Bool = {
            (x: ErosionPainterCell, y: ErosionPainterCell) -> Bool in
            if x.row != y.row { return x.row < y.row }
            return x.column < y.column
        }
        clouds.sort(by: cellBefore)
        return ErosionPainterArrangement(edits: edits, clouds: clouds)
    }

    /// `level` with randomly varied numbers: rain amount, erosion rate, capacity, epochs and both tolerances (nil when
    /// the initializer refuses the variation, for example because its start already wins).
    static func varied(_ level: ErosionPainterLevel, _ random: inout SeededRandom) -> ErosionPainterLevel? {
        let rate: Int = random.int(1...4)
        return try? ErosionPainterLevel(
            id: "varied", seed: level.seed, difficulty: level.difficulty, width: level.width, height: level.height,
            heights: level.heights, floor: level.floor, ceiling: level.ceiling, outlets: level.outlets,
            ridges: level.ridges, basin: level.basin, canyon: level.canyon, drainageTolerance: random.int(0...2),
            depthTolerance: random.int(0...4), editable: level.editable, reserve: level.reserve,
            maxClouds: level.maxClouds, fixedRain: level.fixedRain, rainAmount: random.int(1...8), erosionRate: rate,
            capacity: random.int(rate...8), epochs: random.int(1...32), budget: level.budget, tutorial: level.tutorial)
    }

    // MARK: SC-R02G2301-003 — 500 seeded runs against the reference

    /// Over 500 seeded runs every epoch's heights, order, drains, flow, eroded, deposited and exported values, the
    /// final heights and drains, the ledger, the basin water and the failure equal the independent reference; the
    /// ledger total is unchanged after the edits and every epoch; a load never exceeds its capacity; the report is
    /// repeatable.
    func testFiveHundredSeededRunsEqualTheIndependentReference() {
        let fixtures: [ErosionPainterFixture] = ErosionPainterFixture.all(count: 100)
        var random = SeededRandom(seed: 2_521)
        var runs: Int = 0
        var attempts: Int = 0
        var mismatches: [String] = []
        var codes: [String: Int] = [:]
        var overCapacity: Int = 0
        while runs < 500 && attempts < 5_000 {
            let fixture: ErosionPainterFixture = fixtures[attempts % fixtures.count]
            let mode: Int = attempts % 5
            attempts += 1
            var level: ErosionPainterLevel = fixture.level
            var arrangement: ErosionPainterArrangement = fixture.winning
            if mode == 1 || mode == 2 {
                arrangement = Self.randomArrangement(level, &random)
            } else if mode >= 3 {
                guard let v = Self.varied(level, &random) else { continue }
                level = v
                arrangement = mode == 3 ? fixture.winning : Self.randomArrangement(level, &random)
            }
            let report: ErosionPainterReport = ErosionPainterErosion.report(level, arrangement: arrangement)
            let ref: ReferenceRun = ErosionReference.run(level, arrangement)
            var diffs: [String] = Self.differences(level, arrangement, report, ref)
            if ErosionPainterErosion.report(level, arrangement: arrangement) != report { diffs.append("repeatable") }
            if !diffs.isEmpty && mismatches.count < 5 {
                mismatches.append("run \(runs) (\(level.id), mode \(mode)): " + diffs.joined(separator: "; "))
            }
            if mode == 0 { XCTAssertTrue(report.wins, "fixture \(fixture.level.id) wins with its arrangement") }
            overCapacity += ref.overCapacity
            let code: String = report.failure?.code ?? "won"
            codes[code, default: 0] += 1
            runs += 1
        }
        XCTAssertEqual(runs, 500, "500 runs were drawn")
        XCTAssertEqual(mismatches, [], "kernel and reference disagree")
        XCTAssertEqual(overCapacity, 0, "a load never exceeds q · F (see the capacity hand case)")
        XCTAssertGreaterThan(codes["won", default: 0], 0, "the 500 runs include wins: \(codes)")
        XCTAssertGreaterThan(runs - codes["won", default: 0], 0, "the 500 runs include failures: \(codes)")
    }

    // MARK: SC-R02G2301-004 — hand cases

    /// A hand level of 6 × 4 cells (ceiling 20, outlet (5, 1), one placeable cloud, no fixed rain, budget 8). Row 1 is
    /// a channel from (0, 1) east to the outlet between walls of height 9 in rows 0 and 2; row 3 holds the switch: (0,
    /// 3) and (1, 3) at 8, the rest at 9. The switch cell (0, 3) is editable and a canyon cell targeting east at height
    /// 9: it is a pit at the start (so the start never wins with drainage tolerance 0, and with no rain nothing moves)
    /// and drains east once raised by one. The canyon given is followed by the switch.
    static func hand(row1: [Int] = [8, 7, 6, 5, 4, 3], floor: Int = 0, ridges: [ErosionPainterRidge] = [],
                     basin: [ErosionPainterCell] = [], canyon: [ErosionPainterCanyonCell],
                     drainageTolerance: Int = 0, depthTolerance: Int = 0,
                     editable: [ErosionPainterCell] = [switchCell], reserve: Int = 2, rain: Int = 4, rate: Int = 2,
                     capacity: Int = 4, epochs: Int = 1) throws -> ErosionPainterLevel {
        let wall: [Int] = [9, 9, 9, 9, 9, 9]
        let heights: [[Int]] = [wall, row1, wall, [8, 8, 9, 9, 9, 9]]
        var fullCanyon: [ErosionPainterCanyonCell] = canyon
        fullCanyon.append(ErosionPainterCanyonCell(cell: switchCell, drain: .east, targetHeight: 9))
        return try ErosionPainterLevel(
            id: "hand", seed: 1, difficulty: 1, width: 6, height: 4, heights: heights, floor: floor, ceiling: 20,
            outlets: [outletCell], ridges: ridges, basin: basin, canyon: fullCanyon,
            drainageTolerance: drainageTolerance, depthTolerance: depthTolerance, editable: editable,
            reserve: reserve, maxClouds: 1, fixedRain: [], rainAmount: rain, erosionRate: rate, capacity: capacity,
            epochs: epochs, budget: 8, tutorial: false)
    }

    /// A canyon cell on row 1.
    static func canyon(_ column: Int, _ target: Int, _ drain: ErosionPainterDirection = .east)
        -> ErosionPainterCanyonCell {
        ErosionPainterCanyonCell(cell: ErosionPainterCell(column: column, row: 1), drain: drain, targetHeight: target)
    }

    /// The test arrangement: the switch raised (and `more` edits), one cloud at the head of the channel.
    static func played(_ more: [ErosionPainterEdit] = []) -> ErosionPainterArrangement {
        var edits: [ErosionPainterEdit] = more
        edits.append(ErosionPainterEdit(cell: switchCell, delta: 1))
        return ErosionPainterArrangement(edits: edits, clouds: [headCell])
    }

    /// A row of zeros of the hand levels.
    static let zeros: [Int] = [0, 0, 0, 0, 0, 0]

    /// One epoch, rain 4 at (0, 1), k 2, q 4: every channel cell erodes its drop of 1, the outlet its height 3 down to
    /// the floor; ridge (2, 1) ends at 5: a guard of 4 or 5 holds, a guard of 6 fails `ridge` on epoch 1.
    func testARidgeOneUnitEitherSideOfItsGuard() throws {
        let cell = ErosionPainterCell(column: 2, row: 1)
        let canyon: [ErosionPainterCanyonCell] = [Self.canyon(0, 7), Self.canyon(1, 6), Self.canyon(3, 4),
                                                  Self.canyon(4, 3)]
        for guardHeight in [4, 5, 6] {
            let level = try Self.hand(ridges: [ErosionPainterRidge(cell: cell, guardHeight: guardHeight)],
                                      canyon: canyon)
            let report = ErosionPainterErosion.report(level, arrangement: Self.played())
            XCTAssertEqual(report.finalHeights[1], [7, 6, 5, 4, 3, 0])
            if guardHeight == 6 {
                XCTAssertEqual(report.failure, .ridge(epoch: 1, cell: cell, height: 5, guardHeight: 6))
                XCTAssertFalse(report.wins)
            } else {
                XCTAssertNil(report.failure, "guard \(guardHeight) holds at height 5")
                XCTAssertTrue(report.wins)
            }
            XCTAssertEqual(report.epochs.count, 1)
            assertMatchesReference(level, Self.played())
        }
    }

    /// (1, 1) ends at 6; with depth tolerance 1 a target of 5 or 7 passes, 4 or 8 fails `depth`.
    func testACanyonDepthOneUnitEitherSideOfItsTolerance() throws {
        let cell = ErosionPainterCell(column: 1, row: 1)
        for target in [4, 5, 6, 7, 8] {
            let level = try Self.hand(canyon: [Self.canyon(0, 7), Self.canyon(1, target), Self.canyon(2, 5)],
                                      depthTolerance: 1)
            let report = ErosionPainterErosion.report(level, arrangement: Self.played())
            if target == 4 || target == 8 {
                XCTAssertEqual(report.failure, .depth(cell: cell, height: 6, target: target, tolerance: 1))
            } else {
                XCTAssertNil(report.failure, "target \(target) is within tolerance 1 of 6")
            }
            assertMatchesReference(level, Self.played())
        }
    }

    /// With drainage tolerance 1: no wrong target or one wrong target passes; two fail `drainage` naming the first
    /// mismatching cell (0, 1), its drain east, its target, the count 2 and the tolerance.
    func testADrainageMismatchCountOneEitherSideOfItsTolerance() throws {
        let cases: [[ErosionPainterDirection]] = [[.east, .east], [.south, .east], [.south, .north]]
        for wrong in 0..<cases.count {
            let level = try Self.hand(canyon: [Self.canyon(0, 7, cases[wrong][0]), Self.canyon(1, 6, cases[wrong][1]),
                                               Self.canyon(2, 5)], drainageTolerance: 1)
            let report = ErosionPainterErosion.report(level, arrangement: Self.played())
            if wrong == 2 {
                XCTAssertEqual(report.failure, .drainage(cell: Self.headCell, drain: .toward(.east), target: .south,
                                                         mismatches: 2, tolerance: 1))
            } else {
                XCTAssertNil(report.failure, "\(wrong) mismatches within tolerance 1")
            }
            assertMatchesReference(level, Self.played())
        }
    }

    /// Basin cell (3, 1) at 5: with its east neighbour at 4 it drains east and the run wins; raising that neighbour to
    /// 5 (level with it) makes it a pit that receives flow 4 and the run fails `flood` on epoch 1; a dry pit in the
    /// basin (no cloud) does not flood.
    func testABasinCellOneUnitEitherSideOfBecomingAPit() throws {
        let basinCell = ErosionPainterCell(column: 3, row: 1)
        let neighbour = ErosionPainterCell(column: 4, row: 1)
        let level = try Self.hand(basin: [basinCell], canyon: [Self.canyon(0, 7), Self.canyon(1, 6), Self.canyon(2, 5)],
                                  editable: [neighbour, Self.switchCell])
        let drains = ErosionPainterErosion.report(level, arrangement: Self.played())
        XCTAssertEqual(drains.epochs.first?.drains[1][3], .toward(.east))
        XCTAssertNil(drains.failure)
        XCTAssertEqual(drains.basinWater, 0)
        let raised: ErosionPainterArrangement = Self.played([ErosionPainterEdit(cell: neighbour, delta: 1)])
        let pit = ErosionPainterErosion.report(level, arrangement: raised)
        XCTAssertEqual(pit.epochs.first?.drains[1][3], .pit)
        XCTAssertEqual(pit.epochs.first?.flow[1][3], 4)
        XCTAssertEqual(pit.failure, .flood(epoch: 1, cell: basinCell, flow: 4))
        XCTAssertEqual(pit.basinWater, 4)
        XCTAssertEqual(pit.epochs.count, 1)
        let dry = ErosionPainterArrangement(edits: raised.edits, clouds: [])
        let dryReport = ErosionPainterErosion.report(level, arrangement: dry)
        XCTAssertEqual(dryReport.failure?.code, "depth", "a dry basin pit does not flood; (0, 1) stays at 8")
        assertMatchesReference(level, Self.played())
        assertMatchesReference(level, raised)
        assertMatchesReference(level, dry)
    }

    /// A grid of the hand levels' size filled with `fill`, with [column, row, height] overrides.
    static func grid(fill: Int, _ overrides: [[Int]]) -> [[Int]] {
        var g: [[Int]] = ErosionReference.grid(6, 4, fill)
        for item in overrides { g[item[1]][item[0]] = item[2] }
        return g
    }

    /// (2, 1) at 5 with equal drops of 1 drains north, then east, south and west as the lower directions are levelled;
    /// a greater drop beats a lower direction number.
    func testEqualDropsBrokenByDirection() throws {
        let level = try Self.hand(canyon: [Self.canyon(0, 7)])
        let cases: [([[Int]], ErosionPainterDirection)] = [
            (Self.grid(fill: 9, [[2, 1, 5], [2, 0, 4], [3, 1, 4], [2, 2, 4], [1, 1, 4]]), .north),
            (Self.grid(fill: 9, [[2, 1, 5], [2, 0, 5], [3, 1, 4], [2, 2, 4], [1, 1, 4]]), .east),
            (Self.grid(fill: 9, [[2, 1, 5], [2, 0, 5], [3, 1, 5], [2, 2, 4], [1, 1, 4]]), .south),
            (Self.grid(fill: 9, [[2, 1, 5], [2, 0, 5], [3, 1, 5], [2, 2, 5], [1, 1, 4]]), .west),
            (Self.grid(fill: 9, [[2, 1, 5], [2, 0, 4], [3, 1, 9], [2, 2, 9], [1, 1, 3]]), .west)
        ]
        for (heights, expected) in cases {
            let drains: [[ErosionPainterDrain]] = ErosionPainterErosion.drains(heights, level: level)
            XCTAssertEqual(drains[1][2], .toward(expected))
            XCTAssertEqual(Self.codes(drains), ErosionReference.drains(heights, outlets: [[5, 1]]))
        }
    }

    /// On flat ground every non-outlet cell is a pit and the outlet drains off the land; the order is plain (row,
    /// column) order.
    func testFlatGroundIsAPit() throws {
        let level = try Self.hand(canyon: [Self.canyon(0, 7)])
        let flat: [[Int]] = Self.grid(fill: 5, [])
        let drains: [[ErosionPainterDrain]] = ErosionPainterErosion.drains(flat, level: level)
        var expected: [ErosionPainterCell] = []
        for row in 0..<4 {
            for column in 0..<6 {
                let cell = ErosionPainterCell(column: column, row: row)
                expected.append(cell)
                XCTAssertEqual(drains[row][column], cell == Self.outletCell ? .outlet(0) : .pit, cell.words)
            }
        }
        XCTAssertEqual(ErosionPainterErosion.order(flat), expected)
        XCTAssertEqual(Self.codes(drains), ErosionReference.drains(flat, outlets: [[5, 1]]))
    }

    /// Flow 4 runs the length of the channel; the cells erode 1 each and carry 5 to the outlet, which erodes its 3 down
    /// to the floor and exports 8; the ledger moves 8 from ground to exported and its total stays 195.
    func testAnOutletExportsItsLoad() throws {
        let level = try Self.hand(canyon: [Self.canyon(0, 7), Self.canyon(1, 6), Self.canyon(2, 5)])
        let report = ErosionPainterErosion.report(level, arrangement: Self.played())
        let epoch: ErosionPainterEpoch = try XCTUnwrap(report.epochs.first)
        XCTAssertEqual(epoch.drains[1][5], .outlet(0))
        XCTAssertEqual(epoch.flow[1], [4, 4, 4, 4, 4, 4])
        XCTAssertEqual(epoch.eroded[1], [1, 1, 1, 1, 1, 3])
        XCTAssertEqual(epoch.deposited[1], Self.zeros)
        XCTAssertEqual(epoch.exported, 8)
        XCTAssertEqual(report.finalHeights[1], [7, 6, 5, 4, 3, 0])
        XCTAssertEqual(report.ledger.ground, 186)
        XCTAssertEqual(report.ledger.reserve, 1)
        XCTAssertEqual(report.ledger.exported, 8)
        XCTAssertEqual(report.ledger.total, 195)
        XCTAssertTrue(report.wins)
        assertMatchesReference(level, Self.played())
    }

    /// A load above capacity cannot arise from the law: a non-pit cell passes on at most q · F (L ≤ Q gives L + e ≤ Q,
    /// L > Q gives L − d = Q), and F(c) ≥ Σ F(donors), so by induction along the processing order L(c) ≤ q · F(c)
    /// everywhere (the 500 seeded runs confirm it). The boundary is tested instead: with q · F = 1 the head erodes 1
    /// and every later cell receives a load equal to its capacity, erodes nothing and passes it on, so 1 is exported;
    /// and a pit keeps its whole load: raising (4, 1) to 5 makes (3, 1) a pit that deposits the 3 carried to it.
    func testALoadAtCapacityErodesNothingAndAPitKeepsItsWholeLoad() throws {
        let tight = try Self.hand(canyon: [Self.canyon(2, 6)], rain: 1, rate: 1, capacity: 1)
        let full = ErosionPainterErosion.report(tight, arrangement: Self.played())
        let epoch: ErosionPainterEpoch = try XCTUnwrap(full.epochs.first)
        XCTAssertEqual(epoch.eroded[1], [1, 0, 0, 0, 0, 0])
        XCTAssertEqual(epoch.deposited[1], Self.zeros)
        XCTAssertEqual(epoch.exported, 1)
        XCTAssertTrue(full.wins)
        assertMatchesReference(tight, Self.played())

        let neighbour = ErosionPainterCell(column: 4, row: 1)
        let level = try Self.hand(canyon: [Self.canyon(0, 7)], editable: [neighbour, Self.switchCell])
        let raised: ErosionPainterArrangement = Self.played([ErosionPainterEdit(cell: neighbour, delta: 1)])
        let report = ErosionPainterErosion.report(level, arrangement: raised)
        let pitEpoch: ErosionPainterEpoch = try XCTUnwrap(report.epochs.first)
        XCTAssertEqual(pitEpoch.drains[1][3], .pit)
        XCTAssertEqual(pitEpoch.flow[1], [4, 4, 4, 4, 0, 0])
        XCTAssertEqual(pitEpoch.eroded[1], [1, 1, 1, 0, 0, 0])
        XCTAssertEqual(pitEpoch.deposited[1], [0, 0, 0, 3, 0, 0])
        XCTAssertEqual(pitEpoch.exported, 0)
        XCTAssertEqual(report.finalHeights[1], [7, 6, 5, 8, 5, 3])
        XCTAssertEqual(report.ledger.ground, 195)
        XCTAssertEqual(report.ledger.reserve, 0)
        XCTAssertEqual(report.ledger.total, 195)
        XCTAssertTrue(report.wins)
        assertMatchesReference(level, raised)
    }

    /// Row 1 of 8, 5, 4, 3, 2, 1: with k · F = 8 the head's cut is its drop of 3 and it ends exactly at its receiver's
    /// starting height 5; with k · F = 1 the rate binds and the head erodes 1.
    func testTheCutLimitStopsAtTheReceiversHeight() throws {
        let row1: [Int] = [8, 5, 4, 3, 2, 1]
        let level = try Self.hand(row1: row1, canyon: [Self.canyon(1, 4)])
        let report = ErosionPainterErosion.report(level, arrangement: Self.played())
        let epoch: ErosionPainterEpoch = try XCTUnwrap(report.epochs.first)
        XCTAssertEqual(epoch.eroded[1], [3, 1, 1, 1, 1, 1])
        XCTAssertEqual(epoch.exported, 8)
        XCTAssertEqual(report.finalHeights[1], [5, 4, 3, 2, 1, 0])
        XCTAssertEqual(report.finalHeights[1][0], epoch.heights[1][1], "the cut stops at the receiver's height")
        XCTAssertTrue(report.wins)
        assertMatchesReference(level, Self.played())

        let slow = try Self.hand(row1: row1, canyon: [Self.canyon(1, 4)], rain: 1, rate: 1, capacity: 8)
        let slowReport = ErosionPainterErosion.report(slow, arrangement: Self.played())
        let slowEpoch: ErosionPainterEpoch = try XCTUnwrap(slowReport.epochs.first)
        XCTAssertEqual(slowEpoch.eroded[1], [1, 1, 1, 1, 1, 1])
        XCTAssertEqual(slowEpoch.exported, 6)
        XCTAssertEqual(slowReport.finalHeights[1], [7, 4, 3, 2, 1, 0])
        assertMatchesReference(slow, Self.played())
    }

    /// Floor 1, two epochs: the outlet at 3 cuts 2 to the floor on epoch 1 (exporting 7) and nothing on epoch 2, when
    /// it only passes on the 6 it receives; it never goes below the floor.
    func testTheFloorClampAtAnOutlet() throws {
        let level = try Self.hand(floor: 1, canyon: [Self.canyon(0, 6), Self.canyon(1, 5), Self.canyon(2, 4)],
                                  epochs: 2)
        let report = ErosionPainterErosion.report(level, arrangement: Self.played())
        XCTAssertEqual(report.epochs.count, 2)
        XCTAssertEqual(report.epochs[0].eroded[1], [1, 1, 1, 1, 1, 2])
        XCTAssertEqual(report.epochs[0].exported, 7)
        XCTAssertEqual(report.epochs[1].heights[1], [7, 6, 5, 4, 3, 1])
        XCTAssertEqual(report.epochs[1].eroded[1], [1, 1, 1, 1, 2, 0])
        XCTAssertEqual(report.epochs[1].exported, 6)
        XCTAssertEqual(report.finalHeights[1], [6, 5, 4, 3, 1, 1])
        XCTAssertEqual(report.ledger.exported, 13)
        XCTAssertEqual(report.ledger.ground, 181)
        XCTAssertEqual(report.ledger.total, 195)
        XCTAssertTrue(report.wins)
        assertMatchesReference(level, Self.played())
    }
}
