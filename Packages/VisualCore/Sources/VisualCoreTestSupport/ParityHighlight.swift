// ParityHighlight.swift — feature R03-G06-06 T-R03G0606-052 (agent Y) (CLAUDE.md rule 13). The readback of the
// highlight parity grid that Harmonic Helix's and Ripple Clockwork's input tests each wrote inline
// (`highlightMatchesTheTwinOnEveryCell`): the leak check of the draw, the coverage check (`covers`), the expected
// table of the highlighted twin (`expectedTable(grid:_:)` over `normal(_:)` and `toViewer(_:)`) with the count of
// cells the highlight raises above the plain twin, the comparison (`worstError`), the PROBE line and the raised,
// cell-count and tolerance bounds. Same calls in the same order, so every table and every
// `PROBE input-highlight-parity` value is unchanged.
// Test-only (rule R5). No Testing import: the checks come back as problem texts byte-equal to the games' `#expect`
// comments, and the probe line is printed through `log` (default `print`) exactly where the games print it. No clock,
// no random source, no file access.

extension ParityGrid {
    /// The text of a draw that leaked GPU objects: "highlight-parity: leaked GPU objects". Cost: O(1).
    public static let highlightLeakProblem: String = "highlight-parity: leaked GPU objects"

    /// The text of a highlight that changes no cell of the twin: "the highlight changes the twin on some cell".
    /// Cost: O(1).
    public static let highlightRaisedProblem: String = "the highlight changes the twin on some cell"

    /// The text of a highlight frame that cannot hold the grid: "<width> × <height> pixels, <bytes> bytes" (no name,
    /// as the games' comment). Cost: O(length).
    public static func highlightCoverageProblem(width: Int, height: Int, bytes: Int) -> String {
        "\(width) × \(height) pixels, \(bytes) bytes"
    }

    /// The probe line of a compared highlight grid: "PROBE <probe> max=<worst> raised=<raised>". Cost: O(length).
    public static func highlightProbeLine(_ probe: String, worst: Int, raised: Int) -> String {
        "PROBE \(probe) max=\(worst) raised=\(raised)"
    }

    /// Reads back one drawn highlight parity grid as the games do, in their order:
    ///
    /// 1. `leaked` (the GPU objects `ParityRun.draw` counted) not 0 gives ``highlightLeakProblem``;
    /// 2. `covers(pixels:width:height:grid:)` false gives ``highlightCoverageProblem(width:height:bytes:)`` and
    ///    returns `(nil, 0, problems)`: no table is built, nothing is logged;
    /// 3. otherwise the table `expectedTable(grid:_:)` of `lit(normal(cx), toViewer(cy))` is built, counting every
    ///    cell where `lit` differs from `plain(normal(cx), toViewer(cy))` (`lit` is evaluated first, then `plain`),
    ///    compared by `worstError`, and "PROBE <probe> max=<worst> raised=<raised>" is logged; then no raised cell
    ///    gives ``highlightRaisedProblem``, fewer than grid × grid cells gives "every cell is compared" and a worst
    ///    error above `tolerance` gives "max error <worst>/255" (both without a name, as the games' comments); returns
    ///    `(worst, raised, problems)`.
    ///
    /// `probe` is the whole label after "PROBE " and before " max=", which the game builds as today:
    /// "input-highlight-parity factor=\(factor)" (Helix), "input-highlight-parity gain=\(gain)" (Ripple). `normal`
    /// and `toViewer` default to the shared angle grid (`normal(_:)`, `toViewer(_:)`), which both games use. The
    /// caller records every problem (`Issue.record(Comment(rawValue:))`). Cost: O(width · height) plus 2 · grid²
    /// shading calls. Deterministic for deterministic closures.
    public static func highlightReadback(leaked: Int, pixels: [UInt8], width: Int, height: Int, grid: Int,
                                         tolerance: Int, probe: String,
                                         lit: (_ normal: SIMD3<Double>, _ toViewer: SIMD3<Double>) -> SIMD3<Double>,
                                         plain: (_ normal: SIMD3<Double>, _ toViewer: SIMD3<Double>) -> SIMD3<Double>,
                                         normal: (Int) -> SIMD3<Double> = { ParityGrid.normal($0) },
                                         toViewer: (Int) -> SIMD3<Double> = { ParityGrid.toViewer($0) },
                                         log: (String) -> Void = { print($0) })
        -> (worst: Int?, raised: Int, problems: [String]) {
        var problems: [String] = []
        if leaked != 0 { problems.append(highlightLeakProblem) }
        guard covers(pixels: pixels, width: width, height: height, grid: grid) else {
            problems.append(highlightCoverageProblem(width: width, height: height, bytes: pixels.count))
            return (nil, 0, problems)
        }
        var raised: Int = 0
        let table: [SIMD3<Int>] = expectedTable(grid: grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            let n: SIMD3<Double> = normal(cx)
            let v: SIMD3<Double> = toViewer(cy)
            let highlighted: SIMD3<Double> = lit(n, v)
            let unlit: SIMD3<Double> = plain(n, v)
            if highlighted != unlit { raised += 1 }
            return highlighted
        }
        let compared: (worst: Int, cells: Int) = worstError(pixels: pixels, width: width, height: height, grid: grid,
                                                            expected: table)
        let worst: Int = compared.worst
        log(highlightProbeLine(probe, worst: worst, raised: raised))
        if raised <= 0 { problems.append(highlightRaisedProblem) }
        if compared.cells != grid * grid { problems.append("every cell is compared") }
        if worst > tolerance { problems.append("max error \(worst)/255") }
        return (worst, raised, problems)
    }
}
