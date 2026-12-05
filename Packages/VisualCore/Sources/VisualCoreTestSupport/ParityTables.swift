// ParityTables — feature R03-G05-05 T-R03G0505-035 (agent I) (CLAUDE.md rule 13: maximal logic in shared packages).
// Two pieces every round-three look parity test carried as its own copy
// (Packages/ExperiencesRound03/*/ExperienceTests/*LookParityTests.swift, and the highlight grids of the Ripple
// Clockwork and Harmonic Helix input tests):
//   - `expectedTable(grid:_:)`: the twin's colour of every cell, clamped to 0 … 1, times 255 and rounded to a byte,
//     row-major from cell row 0 (the bottom row, as `gl_FragCoord`): the same expression in the same order as the
//     copies, so every table and every `PROBE look-parity` value is unchanged.
//   - `glslCellPreamble(grid:)`: the opening of the parity fragments' `main` (the `u_resolution` and `color`
//     declarations, the cell from `gl_FragCoord`, the angles a and b and the directions n and v), byte for byte the
//     text the seven copies built, so every parity fragment source is unchanged.
// Test-only (rule R5). No clock, no random source.
import Foundation

extension ParityGrid {
    /// The expected byte of one channel value: `value` clamped to 0 … 1, times 255, rounded to the nearest integer
    /// (half away from zero), exactly as the games' tables computed it.
    ///
    /// Range: 0 … 255 for every finite value; the clamp of a NaN follows `min`/`max`. Cost: O(1). Deterministic.
    public static func byte(_ value: Double) -> Int {
        Int((min(max(value, 0), 1) * 255).rounded())
    }

    /// The expected bytes of a `grid` × `grid` parity grid: `byte` of each channel of `color(cx, cy)` for every cell,
    /// row-major from cell row 0 (index cy · grid + cx; row 0 is the bottom row, as `gl_FragCoord`), the order the
    /// table of `worstError(pixels:width:height:grid:expected:)` reads.
    ///
    /// - Parameters:
    ///   - grid: Cells per side (the games pass `side`, 64); a value below 1 gives an empty table.
    ///   - color: The twin's sRGB-encoded colour of cell (cx, cy), cx and cy in 0 ..< grid; called once per cell,
    ///     row by row (cy outer, cx inner).
    /// - Returns: grid · grid byte triples. Cost: O(grid²) calls of `color`. Deterministic for a deterministic
    ///   `color`.
    public static func expectedTable(grid: Int,
                                     _ color: (_ cx: Int, _ cy: Int) throws -> SIMD3<Double>) rethrows
        -> [SIMD3<Int>] {
        guard grid > 0 else { return [] }
        var table: [SIMD3<Int>] = [SIMD3<Int>](repeating: .zero, count: grid * grid)
        for cy in 0..<grid {
            for cx in 0..<grid {
                let shaded: SIMD3<Double> = try color(cx, cy)
                var bytes: SIMD3<Int> = .zero
                for c in 0..<3 { bytes[c] = byte(shaded[c]) }
                table[cy * grid + cx] = bytes
            }
        }
        return table
    }

    /// The opening of a parity fragment's `main` for a `grid` × `grid` grid, one statement per line, each ending in
    /// "\n" (the body statements follow, indented by four spaces, then "}"):
    ///
    ///     uniform vec2 u_resolution;
    ///     out vec4 color;
    ///     void main() {
    ///         vec2 cell = floor(gl_FragCoord.xy * <grid> / u_resolution);
    ///         float a = <π/2> * cell.x / 63.0;
    ///         float b = <π/2> * cell.y / 63.0;
    ///         vec3 n = vec3(sin(a), 0.0, cos(a));
    ///         vec3 v = vec3(0.0, sin(b), cos(b));
    ///
    /// `<grid>` and `<π/2>` are GLSL float literals in the text of `GLSLLiteral.float` (Swift's shortest round-trip
    /// text, ".0" appended to an integral value: "64.0", "1.5707963267948966"), so n and v are the shader's twins of
    /// `normal(_:)` and `toViewer(_:)`. The fragment must declare nothing named `u_resolution`, `color`, `cell`, `a`,
    /// `b`, `n` or `v` before it.
    ///
    /// Range: `grid` ≥ 1 (the games pass `side`). Cost: O(1). Deterministic.
    public static func glslCellPreamble(grid: Int) -> String {
        let halfPi: String = glslFloat(Double.pi / 2)
        return "uniform vec2 u_resolution;\n"
            + "out vec4 color;\n"
            + "void main() {\n"
            + "    vec2 cell = floor(gl_FragCoord.xy * \(glslFloat(Double(grid))) / u_resolution);\n"
            + "    float a = \(halfPi) * cell.x / 63.0;\n"
            + "    float b = \(halfPi) * cell.y / 63.0;\n"
            + "    vec3 n = vec3(sin(a), 0.0, cos(a));\n"
            + "    vec3 v = vec3(0.0, sin(b), cos(b));\n"
    }

    /// `value` as a GLSL float literal, the text of `GLSLLiteral.float` (VisualCoreShaderSource, which this target
    /// does not depend on): Swift's description, ".0" appended when it has neither "." nor "e"; "0.0" when not
    /// finite. Cost: O(1). Deterministic.
    static func glslFloat(_ value: Double) -> String {
        guard value.isFinite else { return "0.0" }
        let text: String = "\(value)"
        return text.contains(".") || text.contains("e") ? text : text + ".0"
    }
}
