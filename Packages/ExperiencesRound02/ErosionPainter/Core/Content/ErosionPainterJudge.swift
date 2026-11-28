// ErosionPainterJudge — feature 522 (R02-G23-02) T-R02G2302-003 (FR-R02G2302-002; clarification Q3; research R3, R4).
// The solver's lean form of feature 521's judge: the same epochs, drains, processing order, transfer rule, flood and
// ridge checks and canyon judge as `ErosionPainterErosion.report(_:arrangement:)`, on flat arrays and without recording
// the epochs, so the breadth-first search can judge thousands of arrangements on a debug host build. It returns only
// what the loss and the win need — the final heights, the final drains and the first failure — and, when tracked, what
// the generator reads from its probe run (the last epoch's flow, which heights fell and how low, which cells were wet
// pits); the generator's "already won" check uses it too. A test checks that these equal the report's on seeded levels
// and arrangements. Every plan the solver reports is still replayed through the play, which judges with the report.
// Integers only; no clock, no random source.

/// The final heights, drains and failure of a run, on flat arrays indexed row × width + column.
struct ErosionPainterOutcome: Sendable, Equatable {
    /// The heights after the last epoch run.
    let heights: [Int]
    /// The drains on those heights: 0 … 3 toward a direction, 4 a pit, 5 + i outlet i.
    let drains: [Int]
    /// The first failure, or nil when the run wins.
    let failure: ErosionPainterFailure?
    /// What the generator reads from a tracked run (nil when not tracked).
    let track: ErosionPainterTrack?

    /// Whether the run wins.
    var wins: Bool { failure == nil }

    /// The drain code of a pit.
    static let pit = 4
    /// The drain code of outlet 0; outlet i is `outlet + i`.
    static let outlet = 5

    /// The drain of a code.
    static func drain(_ code: Int) -> ErosionPainterDrain {
        if code < pit, let direction = ErosionPainterDirection(rawValue: code) { return .toward(direction) }
        if code == pit { return .pit }
        return .outlet(code - outlet)
    }
}

/// What the generator reads from a tracked run, on flat arrays: equal to what the report's epochs show.
struct ErosionPainterTrack: Sendable, Equatable {
    /// Every cell's flow in the last epoch run.
    let lastFlow: [Int]
    /// Whether the cell's height fell in some epoch run.
    let fell: [Bool]
    /// The cell's lowest height in the run, its start (edits applied) included.
    let lowest: [Int]
    /// Whether the cell was a pit receiving water in some epoch run.
    let wetPit: [Bool]
}

/// The lean judge of Erosion Painter.
enum ErosionPainterJudge {
    /// The drain codes of the flat heights `h` on `level`.
    static func drains(_ h: [Int], level: ErosionPainterLevel, outletOf: [Int]) -> [Int] {
        let width: Int = level.width
        let height: Int = level.height
        var result: [Int] = [Int](repeating: ErosionPainterOutcome.pit, count: width * height)
        for row in 0..<height {
            for column in 0..<width {
                let i: Int = row * width + column
                if outletOf[i] >= 0 {
                    result[i] = ErosionPainterOutcome.outlet + outletOf[i]
                    continue
                }
                // North, east, south, west: the greatest strict drop, ties to the lower direction.
                let here: Int = h[i]
                var best: Int = ErosionPainterOutcome.pit
                var bestDrop: Int = 0
                if row > 0 && here - h[i - width] > bestDrop {
                    bestDrop = here - h[i - width]
                    best = 0
                }
                if column < width - 1 && here - h[i + 1] > bestDrop {
                    bestDrop = here - h[i + 1]
                    best = 1
                }
                if row < height - 1 && here - h[i + width] > bestDrop {
                    bestDrop = here - h[i + width]
                    best = 2
                }
                if column > 0 && here - h[i - 1] > bestDrop { best = 3 }
                result[i] = best
            }
        }
        return result
    }

    /// The outcome of `arrangement` on `level`: equal to the report's final heights, final drains and failure.
    /// With `tracking` the outcome also carries the run's ``ErosionPainterTrack``.
    static func outcome(_ level: ErosionPainterLevel, arrangement: ErosionPainterArrangement,
                        tracking: Bool = false) -> ErosionPainterOutcome {
        let width: Int = level.width
        let height: Int = level.height
        let count: Int = width * height
        var h: [Int] = []
        h.reserveCapacity(count)
        for line in level.heights { h.append(contentsOf: line) }
        for edit in arrangement.edits where level.contains(edit.cell) {
            h[edit.cell.row * width + edit.cell.column] += edit.delta
        }
        var rain: [Int] = [Int](repeating: 0, count: count)
        for c in level.fixedRain where level.contains(c) { rain[c.row * width + c.column] = level.rainAmount }
        for c in arrangement.clouds where level.contains(c) { rain[c.row * width + c.column] = level.rainAmount }
        var outletOf: [Int] = [Int](repeating: -1, count: count)
        for (i, c) in level.outlets.enumerated() { outletOf[c.row * width + c.column] = i }
        let rate: Int = level.erosionRate
        let capacity: Int = level.capacity
        var failure: ErosionPainterFailure?
        var keys: [Int] = [Int](repeating: 0, count: count)  // the processing order
        let pit: Int = ErosionPainterOutcome.pit
        let outlet: Int = ErosionPainterOutcome.outlet
        let floor: Int = level.floor
        var lastFlow: [Int] = []
        var fell: [Bool] = tracking ? [Bool](repeating: false, count: count) : []
        var lowest: [Int] = tracking ? h : []
        var wetPit: [Bool] = tracking ? [Bool](repeating: false, count: count) : []
        for epoch in 1...level.epochs {
            let drains: [Int] = Self.drains(h, level: level, outletOf: outletOf)
            // The processing order by a counting sort: descending height, ties ascending (row, column).
            var top: Int = h[0]
            var bottom: Int = h[0]
            for value in h {
                if value > top { top = value }
                if value < bottom { bottom = value }
            }
            var start: [Int] = [Int](repeating: 0, count: top - bottom + 2)
            for value in h { start[top - value + 1] += 1 }
            for b in 1..<start.count { start[b] += start[b - 1] }
            for i in 0..<count {
                let b: Int = top - h[i]
                keys[start[b]] = i
                start[b] += 1
            }
            var flow: [Int] = rain
            var load: [Int] = [Int](repeating: 0, count: count)
            var change: [Int] = [Int](repeating: 0, count: count)
            for i in keys {
                let drain: Int = drains[i]
                if drain == pit {
                    change[i] = load[i]
                    continue
                }
                let f: Int = flow[i]
                let l: Int = load[i]
                let q: Int = capacity * f
                var cut: Int
                var j: Int = -1
                if drain >= outlet {
                    cut = h[i] - floor
                } else {
                    switch drain {
                    case 0: j = i - width
                    case 1: j = i + 1
                    case 2: j = i + width
                    default: j = i - 1
                    }
                    cut = h[i] - h[j]
                }
                if cut < 0 { cut = 0 }
                var out: Int
                if l > q {
                    change[i] = l - q
                    out = q
                } else {
                    let e: Int = min(rate * f, q - l, cut)
                    change[i] = -e
                    out = l + e
                }
                if j >= 0 {
                    flow[j] += f
                    load[j] += out
                }
            }
            if tracking {
                lastFlow = flow
                for i in 0..<count where drains[i] == pit && flow[i] > 0 { wetPit[i] = true }
            }
            for c in level.basin {
                let i: Int = c.row * width + c.column
                if drains[i] == ErosionPainterOutcome.pit && flow[i] > 0 {
                    failure = .flood(epoch: epoch, cell: c, flow: flow[i])
                    break
                }
            }
            if failure != nil { break }
            for i in 0..<count { h[i] += change[i] }
            if tracking {
                for i in 0..<count where change[i] < 0 {
                    fell[i] = true
                    lowest[i] = min(lowest[i], h[i])
                }
            }
            for ridge in level.ridges {
                let value: Int = h[ridge.cell.row * width + ridge.cell.column]
                if value < ridge.guardHeight {
                    failure = .ridge(epoch: epoch, cell: ridge.cell, height: value, guardHeight: ridge.guardHeight)
                    break
                }
            }
            if failure != nil { break }
        }
        let finalDrains: [Int] = drains(h, level: level, outletOf: outletOf)
        if failure == nil {
            var mismatches: Int = 0
            var first: ErosionPainterCanyonCell?
            for target in level.canyon
            where finalDrains[target.cell.row * width + target.cell.column] != target.drain.rawValue {
                mismatches += 1
                if first == nil { first = target }
            }
            if mismatches > level.drainageTolerance, let first {
                let code: Int = finalDrains[first.cell.row * width + first.cell.column]
                failure = .drainage(cell: first.cell, drain: ErosionPainterOutcome.drain(code), target: first.drain,
                                    mismatches: mismatches, tolerance: level.drainageTolerance)
            } else {
                for target in level.canyon {
                    let value: Int = h[target.cell.row * width + target.cell.column]
                    if abs(value - target.targetHeight) > level.depthTolerance {
                        failure = .depth(cell: target.cell, height: value, target: target.targetHeight,
                                         tolerance: level.depthTolerance)
                        break
                    }
                }
            }
        }
        let track: ErosionPainterTrack? = tracking
            ? ErosionPainterTrack(lastFlow: lastFlow, fell: fell, lowest: lowest, wetPit: wetPit) : nil
        return ErosionPainterOutcome(heights: h, drains: finalDrains, failure: failure, track: track)
    }
}
