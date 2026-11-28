// ErosionPainterErosion — feature 521 (R02-G23-01) T-R02G2301-002 (FR-R02G2301-002 … 006, 014, 015; clarifications
// Q1 … Q3, Q5; research R2 … R10). The exact grid, drainage, flow, erosion, deposition, material ledger and judge of
// Erosion Painter. Cells are (column, row) from (0, 0); four neighbours numbered clockwise from north, 0 N … 3 W.
// Every value is a whole number. One epoch: drains from the heights at its start (an outlet drains `outlet`; a
// non-outlet cell with no strictly lower neighbour is a `pit`; otherwise toward the greatest drop, ties to the lower
// direction); rain a per fixed or placed cloud; cells in descending height, ties ascending (row, column), so every
// donor comes before its receiver; flow F = rain + Σ donor flow; capacity Q = q · F; cut limit u = h − h(receiver)
// (h − floor at an outlet, 0 at a pit); if L > Q: d = L − Q, e = 0, else d = 0, e = min(k · F, Q − L, u); a pit
// deposits all it receives; outlets export; the changes are applied together at the epoch's end. The ledger total =
// ground + reserve + exported never changes. The judge: after routing `flood`, after the epoch `ridge`, after the last
// epoch `drainage` (on the final heights), then `depth`; otherwise won. The report holds ordered arrays only, never
// dictionaries, so its iteration order is fixed on every device; it is exact, computed after every action and never
// decides by itself.

/// A cell of the grid, named (column, row) from (0, 0) at the top left; ordered by (row, column).
public struct ErosionPainterCell: Sendable, Hashable, Codable, Comparable {
    /// The column, 0 … width − 1.
    public let column: Int
    /// The row, 0 … height − 1, increasing downward.
    public let row: Int

    /// The cell at `column`, `row`.
    public init(column: Int, row: Int) {
        self.column = column
        self.row = row
    }

    /// Orders cells by row, then column.
    public static func < (a: ErosionPainterCell, b: ErosionPainterCell) -> Bool {
        (a.row, a.column) < (b.row, b.column)
    }

    /// The neighbouring cell one step in `direction` (it may lie off the grid).
    public func moved(_ direction: ErosionPainterDirection) -> ErosionPainterCell {
        let o = direction.offset
        return ErosionPainterCell(column: column + o.column, row: row + o.row)
    }

    /// The cell in words, "(4, 2)".
    public var words: String { "(\(column), \(row))" }
}

/// One of the four neighbour directions, numbered clockwise from north: 0 … 3 (N, E, S, W).
public enum ErosionPainterDirection: Int, Sendable, Codable, CaseIterable, Comparable {
    case north, east, south, west

    /// The column and row change of one step: (0,−1), (1,0), (0,1), (−1,0).
    public var offset: (column: Int, row: Int) {
        switch self {
        case .north: (0, -1)
        case .east: (1, 0)
        case .south: (0, 1)
        case .west: (-1, 0)
        }
    }

    /// The compass name, "east".
    public var words: String {
        switch self {
        case .north: "north"
        case .east: "east"
        case .south: "south"
        case .west: "west"
        }
    }

    /// Orders directions by number.
    public static func < (a: ErosionPainterDirection, b: ErosionPainterDirection) -> Bool {
        a.rawValue < b.rawValue
    }
}

/// Where a cell's water goes.
public enum ErosionPainterDrain: Sendable, Hashable, Codable {
    /// To the neighbour in this direction, the greatest strict drop (ties to the lower direction).
    case toward(ErosionPainterDirection)
    /// Off the land: the cell is the outlet with this 0-based index.
    case outlet(Int)
    /// Nowhere: a non-outlet cell with no strictly lower neighbour, where water pools.
    case pit

    /// The drain in words: "drains east", "drains off the land at outlet 1" or "pools here".
    public var words: String {
        switch self {
        case let .toward(direction): "drains \(direction.words)"
        case let .outlet(index): "drains off the land at outlet \(index + 1)"
        case .pit: "pools here"
        }
    }
}

/// A height edit of the player: the sum of the raises (+1), lowers (−1) and spillways (−2) on one editable cell.
public struct ErosionPainterEdit: Sendable, Hashable, Codable {
    /// The edited cell.
    public let cell: ErosionPainterCell
    /// The height change, never 0 in an arrangement.
    public let delta: Int

    /// An edit of `delta` on `cell`.
    public init(cell: ErosionPainterCell, delta: Int) {
        self.cell = cell
        self.delta = delta
    }
}

/// What the player changes: height edits on editable cells and placed rain clouds.
public struct ErosionPainterArrangement: Sendable, Hashable, Codable {
    /// The edits, sorted by cell, one per cell, none with delta 0.
    public let edits: [ErosionPainterEdit]
    /// The placed clouds (fixed rain excluded), sorted by cell, each once.
    public let clouds: [ErosionPainterCell]

    /// An arrangement of these edits and clouds in canonical form: edits of one cell summed, zero edits dropped,
    /// clouds de-duplicated, both sorted by cell.
    public init(edits: [ErosionPainterEdit], clouds: [ErosionPainterCell]) {
        var merged: [ErosionPainterEdit] = []
        for edit in edits.sorted(by: { $0.cell < $1.cell }) {
            if let last = merged.last, last.cell == edit.cell {
                merged[merged.count - 1] = ErosionPainterEdit(cell: edit.cell, delta: last.delta + edit.delta)
            } else {
                merged.append(edit)
            }
        }
        var kept: [ErosionPainterEdit] = []
        for edit in merged where edit.delta != 0 { kept.append(edit) }
        self.edits = kept
        self.clouds = Set(clouds).sorted()
    }

    /// The edit delta of `cell`, 0 when it is not edited.
    public func delta(at cell: ErosionPainterCell) -> Int {
        for edit in edits where edit.cell == cell { return edit.delta }
        return 0
    }

    private enum Keys: String, CodingKey { case edits, clouds }

    /// Decodes an arrangement through the canonical initializer.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        self.init(edits: try c.decode([ErosionPainterEdit].self, forKey: .edits),
                  clouds: try c.decode([ErosionPainterCell].self, forKey: .clouds))
    }

    /// Encodes the edits and clouds.
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        try c.encode(edits, forKey: .edits)
        try c.encode(clouds, forKey: .clouds)
    }
}

/// A protected ridge cell and the height it must keep.
public struct ErosionPainterRidge: Sendable, Hashable, Codable {
    /// The ridge cell.
    public let cell: ErosionPainterCell
    /// The guarded height: the run fails `ridge` when the cell falls below it.
    public let guardHeight: Int

    /// A ridge at `cell` guarded at `guardHeight`.
    public init(cell: ErosionPainterCell, guardHeight: Int) {
        self.cell = cell
        self.guardHeight = guardHeight
    }
}

/// A cell of the target canyon: where its water must drain and the height it must reach.
public struct ErosionPainterCanyonCell: Sendable, Hashable, Codable {
    /// The canyon cell.
    public let cell: ErosionPainterCell
    /// The target drain direction on the final heights.
    public let drain: ErosionPainterDirection
    /// The target height after the last epoch.
    public let targetHeight: Int

    /// A canyon cell at `cell` that must drain toward `drain` and end at `targetHeight`.
    public init(cell: ErosionPainterCell, drain: ErosionPainterDirection, targetHeight: Int) {
        self.cell = cell
        self.drain = drain
        self.targetHeight = targetHeight
    }
}

/// Why a run failed.
public enum ErosionPainterFailure: Sendable, Hashable, Codable {
    /// A flood basin cell was a pit receiving water (flow > 0) at an epoch (judged after routing).
    case flood(epoch: Int, cell: ErosionPainterCell, flow: Int)
    /// A ridge cell fell below its guarded height at an epoch (judged after the epoch's changes).
    case ridge(epoch: Int, cell: ErosionPainterCell, height: Int, guardHeight: Int)
    /// More canyon cells than the tolerance drain elsewhere than their target on the final heights; the first
    /// mismatching cell in canyon order, its drain, its target, the mismatch count and the tolerance.
    case drainage(cell: ErosionPainterCell, drain: ErosionPainterDrain, target: ErosionPainterDirection,
                  mismatches: Int, tolerance: Int)
    /// A canyon cell's final height is off its target by more than the tolerance (the first in canyon order).
    case depth(cell: ErosionPainterCell, height: Int, target: Int, tolerance: Int)

    /// The failure code: flood, ridge, drainage or depth.
    public var code: String {
        switch self {
        case .flood: "flood"
        case .ridge: "ridge"
        case .drainage: "drainage"
        case .depth: "depth"
        }
    }
}

/// One epoch of the predicted run; every grid is [row][column].
public struct ErosionPainterEpoch: Sendable, Equatable {
    /// The epoch, 1 … E.
    public let index: Int
    /// The heights at the epoch's start.
    public let heights: [[Int]]
    /// Every cell's drain from those heights.
    public let drains: [[ErosionPainterDrain]]
    /// Every cell's flow F: its rain plus every donor's flow.
    public let flow: [[Int]]
    /// The ground each cell's water took (e).
    public let eroded: [[Int]]
    /// The ground dropped on each cell (d).
    public let deposited: [[Int]]
    /// The ground that left the land at the outlets this epoch.
    public let exported: Int

    /// An epoch of these values.
    public init(index: Int, heights: [[Int]], drains: [[ErosionPainterDrain]], flow: [[Int]], eroded: [[Int]],
                deposited: [[Int]], exported: Int) {
        self.index = index
        self.heights = heights
        self.drains = drains
        self.flow = flow
        self.eroded = eroded
        self.deposited = deposited
        self.exported = exported
    }
}

/// The material ledger: ground on the grid, reserve left and ground exported (cumulative).
public struct ErosionPainterLedger: Sendable, Equatable {
    /// Σ heights.
    public let ground: Int
    /// The reserve left by the arrangement's edits.
    public let reserve: Int
    /// The ground that left at the outlets, summed over the epochs run.
    public let exported: Int

    /// A ledger of these values.
    public init(ground: Int, reserve: Int, exported: Int) {
        self.ground = ground
        self.reserve = reserve
        self.exported = exported
    }

    /// ground + reserve + exported: equal to the level's Σ heights + reserve after every edit and epoch.
    public var total: Int { ground + reserve + exported }
}

/// The erosion report of an arrangement: every epoch of the predicted run, the final terrain, the ledger and the
/// judge.
public struct ErosionPainterReport: Sendable, Equatable {
    /// The heights with the arrangement applied, before any rain, [row][column].
    public let startHeights: [[Int]]
    /// The epochs run, in order; a `flood` or `ridge` failure stops the run at the failing epoch, which is the last
    /// (a `flood` epoch is recorded with its routing and nothing applied).
    public let epochs: [ErosionPainterEpoch]
    /// The heights after the last epoch run.
    public let finalHeights: [[Int]]
    /// Every cell's drain on the final heights.
    public let finalDrains: [[ErosionPainterDrain]]
    /// The ledger after the last epoch run.
    public let ledger: ErosionPainterLedger
    /// The flow into flood basin pits at the failing or last epoch.
    public let basinWater: Int
    /// The first failure, or nil when the run wins.
    public let failure: ErosionPainterFailure?

    /// A report of these values.
    public init(startHeights: [[Int]], epochs: [ErosionPainterEpoch], finalHeights: [[Int]],
                finalDrains: [[ErosionPainterDrain]], ledger: ErosionPainterLedger, basinWater: Int,
                failure: ErosionPainterFailure?) {
        self.startHeights = startHeights
        self.epochs = epochs
        self.finalHeights = finalHeights
        self.finalDrains = finalDrains
        self.ledger = ledger
        self.basinWater = basinWater
        self.failure = failure
    }

    /// Whether the run wins.
    public var wins: Bool { failure == nil }
}

/// The drainage, flow, erosion, ledger and judge of Erosion Painter.
public enum ErosionPainterErosion {
    /// Every cell's drain on `heights` ([row][column], the level's size): an outlet drains `outlet`; a non-outlet cell
    /// drains toward the neighbour of greatest strict drop, ties to the lower direction; otherwise it is a pit.
    public static func drains(_ heights: [[Int]], level: ErosionPainterLevel) -> [[ErosionPainterDrain]] {
        let width = level.width
        let height = level.height
        var outletOf = [Int](repeating: -1, count: width * height)
        for (i, c) in level.outlets.enumerated() { outletOf[c.row * width + c.column] = i }
        var result: [[ErosionPainterDrain]] = []
        for row in 0..<height {
            var line: [ErosionPainterDrain] = []
            for column in 0..<width {
                let outlet = outletOf[row * width + column]
                if outlet >= 0 {
                    line.append(.outlet(outlet))
                    continue
                }
                let here = heights[row][column]
                var best: ErosionPainterDirection?
                var bestDrop = 0
                for d in ErosionPainterDirection.allCases {
                    let n = ErosionPainterCell(column: column, row: row).moved(d)
                    guard n.column >= 0, n.column < width, n.row >= 0, n.row < height else { continue }
                    let drop = here - heights[n.row][n.column]
                    if drop > bestDrop {
                        bestDrop = drop
                        best = d
                    }
                }
                if let best { line.append(.toward(best)) } else { line.append(.pit) }
            }
            result.append(line)
        }
        return result
    }

    /// Every cell of `heights` in processing order: descending height, ties ascending (row, column).
    public static func order(_ heights: [[Int]]) -> [ErosionPainterCell] {
        var cells: [ErosionPainterCell] = []
        for row in heights.indices {
            for column in heights[row].indices { cells.append(ErosionPainterCell(column: column, row: row)) }
        }
        cells.sort { (a: ErosionPainterCell, b: ErosionPainterCell) -> Bool in
            let ha = heights[a.row][a.column]
            let hb = heights[b.row][b.column]
            if ha != hb { return ha > hb }
            return a < b
        }
        return cells
    }

    /// The rule of one cell: with flow F, incoming load L, cut limit u, rate k and capacity factor q, returns the
    /// eroded e, deposited d and outgoing load. A pit deposits all and passes nothing; if L > q · F the excess is
    /// deposited and nothing eroded; otherwise e = min(k · F, q · F − L, u) and the load out is L + e.
    ///
    /// Deposition away from a pit cannot happen in a run (a load out never exceeds q · F of its cell and flow only
    /// grows downstream), so this rule is tested directly as well.
    static func transfer(flow: Int, load: Int, cut: Int, rate: Int, capacity: Int,
                         pit: Bool) -> (eroded: Int, deposited: Int, out: Int) {
        if pit { return (0, load, 0) }
        let q = capacity * flow
        if load > q { return (0, load - q, q) }
        let e = min(rate * flow, q - load, max(0, cut))
        return (e, 0, load + e)
    }

    /// The erosion report of `arrangement` on `level`: E epochs of rain, routing, erosion and deposition, judged
    /// epoch by epoch (after routing `flood`, after the epoch's changes `ridge`; a failure ends the run after that
    /// epoch, whose changes are applied), then after the last epoch `drainage` on the final heights and `depth`.
    public static func report(_ level: ErosionPainterLevel,
                              arrangement: ErosionPainterArrangement) -> ErosionPainterReport {
        let width = level.width
        let height = level.height
        let count = width * height
        func index(_ c: ErosionPainterCell) -> Int { c.row * width + c.column }
        func grid(_ flat: [Int]) -> [[Int]] {
            var rows: [[Int]] = []
            for row in 0..<height { rows.append(Array(flat[(row * width)..<((row + 1) * width)])) }
            return rows
        }
        let startHeights = level.heights(with: arrangement)
        var h: [Int] = []
        for line in startHeights { h.append(contentsOf: line) }
        var rain = [Int](repeating: 0, count: count)
        for c in level.fixedRain + arrangement.clouds where level.contains(c) { rain[index(c)] = level.rainAmount }
        var exported = 0
        var epochs: [ErosionPainterEpoch] = []
        var failure: ErosionPainterFailure?
        var basinWater = 0

        for epoch in 1...level.epochs {
            let heights = grid(h)
            let drains = Self.drains(heights, level: level)
            var flow = rain
            var load = [Int](repeating: 0, count: count)
            var eroded = [Int](repeating: 0, count: count)
            var deposited = [Int](repeating: 0, count: count)
            var out = 0
            for c in order(heights) {
                let i = index(c)
                switch drains[c.row][c.column] {
                case .pit:
                    let t = transfer(flow: flow[i], load: load[i], cut: 0, rate: level.erosionRate,
                                     capacity: level.capacity, pit: true)
                    deposited[i] = t.deposited
                case .outlet:
                    let t = transfer(flow: flow[i], load: load[i], cut: h[i] - level.floor, rate: level.erosionRate,
                                     capacity: level.capacity, pit: false)
                    eroded[i] = t.eroded
                    deposited[i] = t.deposited
                    out += t.out
                case let .toward(d):
                    let j = index(c.moved(d))
                    let t = transfer(flow: flow[i], load: load[i], cut: h[i] - h[j], rate: level.erosionRate,
                                     capacity: level.capacity, pit: false)
                    eroded[i] = t.eroded
                    deposited[i] = t.deposited
                    flow[j] += flow[i]
                    load[j] += t.out
                }
            }
            var water = 0
            var flood: ErosionPainterFailure?
            for c in level.basin where drains[c.row][c.column] == .pit && flow[index(c)] > 0 {
                water += flow[index(c)]
                if flood == nil { flood = .flood(epoch: epoch, cell: c, flow: flow[index(c)]) }
            }
            basinWater = water
            if let flood {
                // Judged after routing (data-model.md, step 5): the flooding epoch is recorded with its routing and
                // flow, and none of its erosion, deposition or export is applied.
                let none = [Int](repeating: 0, count: count)
                epochs.append(ErosionPainterEpoch(index: epoch, heights: heights, drains: drains, flow: grid(flow),
                                                  eroded: grid(none), deposited: grid(none), exported: 0))
                failure = flood
                break
            }
            for i in 0..<count { h[i] = h[i] - eroded[i] + deposited[i] }
            exported += out
            epochs.append(ErosionPainterEpoch(index: epoch, heights: heights, drains: drains, flow: grid(flow),
                                              eroded: grid(eroded), deposited: grid(deposited), exported: out))
            for ridge in level.ridges where h[index(ridge.cell)] < ridge.guardHeight {
                failure = .ridge(epoch: epoch, cell: ridge.cell, height: h[index(ridge.cell)],
                                 guardHeight: ridge.guardHeight)
                break
            }
            if failure != nil { break }
        }

        let finalHeights = grid(h)
        let finalDrains = drains(finalHeights, level: level)
        if failure == nil { failure = judgeCanyon(level, heights: finalHeights, drains: finalDrains) }
        var ground = 0
        for value in h { ground += value }
        let ledger = ErosionPainterLedger(ground: ground, reserve: level.reserveLeft(with: arrangement),
                                          exported: exported)
        return ErosionPainterReport(startHeights: startHeights, epochs: epochs, finalHeights: finalHeights,
                                    finalDrains: finalDrains, ledger: ledger, basinWater: basinWater,
                                    failure: failure)
    }

    /// The judge after the last epoch: more than t_d canyon cells draining elsewhere than their target fails
    /// `drainage` (the first mismatching cell in canyon order), then the first canyon cell with |h − target| > t_h
    /// fails `depth`; otherwise nil.
    static func judgeCanyon(_ level: ErosionPainterLevel, heights: [[Int]],
                            drains: [[ErosionPainterDrain]]) -> ErosionPainterFailure? {
        var mismatches = 0
        var first: ErosionPainterCanyonCell?
        for target in level.canyon where drains[target.cell.row][target.cell.column] != .toward(target.drain) {
            mismatches += 1
            if first == nil { first = target }
        }
        if mismatches > level.drainageTolerance, let first {
            return .drainage(cell: first.cell, drain: drains[first.cell.row][first.cell.column], target: first.drain,
                             mismatches: mismatches, tolerance: level.drainageTolerance)
        }
        for target in level.canyon {
            let value = heights[target.cell.row][target.cell.column]
            if abs(value - target.targetHeight) > level.depthTolerance {
                return .depth(cell: target.cell, height: value, target: target.targetHeight,
                              tolerance: level.depthTolerance)
            }
        }
        return nil
    }
}
