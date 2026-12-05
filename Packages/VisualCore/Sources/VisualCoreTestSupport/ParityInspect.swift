// ParityInspect.swift — feature R03-G05-09 T-R03G0509-003 (agent G) (research D9, lift M2): the inspection of one
// parity grid that Harmonic Archipelago, Prism Symphony, Ripple Clockwork and Harmonic Helix each wrote inline
// (look parity A 196-209, P 186-198 and 306-323, R 140-150, H 116-125; golden parity R 172-183, H 176-184): the
// draw's own issues, the coverage check (`ParityGrid.covers`), the worst error per cell (`ParityGrid.worstError`),
// the PROBE line, the cell count and the tolerance bound. Additive: no existing signature or behaviour changes.
// Test-only (rule R5). No Testing import: the checks come back as problem texts byte-equal to the games' `#expect`
// comments, and the probe line is printed through `log` (default `print`) exactly where the games print it. No clock,
// no random source, no file access.

extension ParityGrid {
    /// The text of a draw that reported issues: "<name>: <issues>" (the array's description, as the games'
    /// `#expect(frame.issues.isEmpty, "\(name): \(frame.issues)")`). Cost: O(total issue length).
    public static func issuesProblem(name: String, issues: [String]) -> String {
        "\(name): \(issues)"
    }

    /// The text of a frame that cannot hold the grid: "<name>: <width> × <height> pixels, <bytes> bytes".
    /// Cost: O(length).
    public static func coverageProblem(name: String, width: Int, height: Int, bytes: Int) -> String {
        "\(name): \(width) × \(height) pixels, \(bytes) bytes"
    }

    /// The text of a grid not compared in full: "<name>: every cell is compared". Cost: O(length).
    public static func cellsProblem(name: String) -> String {
        "\(name): every cell is compared"
    }

    /// The text of a grid over its bound: "<name>: max error <worst>/255". Cost: O(length).
    public static func toleranceProblem(name: String, worst: Int) -> String {
        "\(name): max error \(worst)/255"
    }

    /// The probe line of a compared grid: "PROBE <probe> <worst>". Cost: O(length).
    public static func probeLine(_ probe: String, worst: Int) -> String {
        "PROBE \(probe) \(worst)"
    }

    /// Inspects one drawn parity grid as the games do, in their order:
    ///
    /// 1. `issues` (the draw's own, `ParityFrame.issues`; the default `[]` for a render that checks them itself, as
    ///    Ripple's and Helix's `render`) not empty gives `issuesProblem`;
    /// 2. `covers(pixels:width:height:grid:)` false gives `coverageProblem` and returns `(nil, problems)`:
    ///    `expected` is not evaluated, nothing is logged and the grid does not count;
    /// 3. otherwise `expected()` (grid × grid colours, row 0 first) is compared by `worstError`, the line
    ///    "PROBE <probe> <worst>" is logged, then fewer than grid × grid cells gives `cellsProblem` and a worst
    ///    error above `tolerance` gives `toleranceProblem`; returns `(worst, problems)`.
    ///
    /// `name` names the grid in every problem (the case name); `probe` is the whole label after "PROBE " and before
    /// the value, which the game builds as today: "look-parity \(name)" (Archipelago, Prism, Ripple and Helix look
    /// parity), "parity-grid \(className) t\(tier)" (Prism's tier grids), "golden-parity \(className) t\(tier)"
    /// (Ripple's and Helix's golden parity). The caller records every problem (`Issue.record(Comment(rawValue:))`)
    /// and counts the grid when `worst` is non-nil. Cost: O(width · height) plus one evaluation of `expected`.
    /// Deterministic.
    public static func inspect(pixels: [UInt8], width: Int, height: Int, grid: Int,
                               expected: @autoclosure () -> [SIMD3<Int>], tolerance: Int, name: String,
                               probe: String, issues: [String] = [],
                               log: (String) -> Void = { print($0) }) -> (worst: Int?, problems: [String]) {
        var problems: [String] = []
        if !issues.isEmpty { problems.append(issuesProblem(name: name, issues: issues)) }
        guard covers(pixels: pixels, width: width, height: height, grid: grid) else {
            problems.append(coverageProblem(name: name, width: width, height: height, bytes: pixels.count))
            return (nil, problems)
        }
        let table: [SIMD3<Int>] = expected()
        let result: (worst: Int, cells: Int) = worstError(pixels: pixels, width: width, height: height, grid: grid,
                                                          expected: table)
        log(probeLine(probe, worst: result.worst))
        if result.cells != grid * grid { problems.append(cellsProblem(name: name)) }
        if result.worst > tolerance { problems.append(toleranceProblem(name: name, worst: result.worst)) }
        return (result.worst, problems)
    }
}
