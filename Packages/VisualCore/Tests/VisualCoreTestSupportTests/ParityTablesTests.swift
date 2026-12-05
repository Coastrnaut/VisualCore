// ParityTablesTests — feature R03-G05-05 T-R03G0505-035 (agent I) (CLAUDE.md rule 13): `ParityGrid.byte`,
// `ParityGrid.expectedTable(grid:_:)` and `ParityGrid.glslCellPreamble(grid:)` equal the copies the round-three look
// parity tests carried (the copies' code written out here): the table cell by cell, the preamble byte for byte in
// both spellings the games used (GLSLLiteral text and plain Swift interpolation of the Double). No clock, no random
// source.
import Foundation
import Testing
import VisualCoreTestSupport

/// The games' table loop, as written in each `*LookParityTests.swift`.
private func copiedTable(grid: Int, _ color: (Int, Int) -> SIMD3<Double>) -> [SIMD3<Int>] {
    var table: [SIMD3<Int>] = [SIMD3<Int>](repeating: .zero, count: grid * grid)
    for cy in 0..<grid {
        for cx in 0..<grid {
            let shaded: SIMD3<Double> = color(cx, cy)
            var bytes: SIMD3<Int> = .zero
            for c in 0..<3 { bytes[c] = Int((min(max(shaded[c], 0), 1) * 255).rounded()) }
            table[cy * grid + cx] = bytes
        }
    }
    return table
}

/// A colour that crosses both clamp ends and many rounding steps over the grid.
private func sweep(_ cx: Int, _ cy: Int) -> SIMD3<Double> {
    let x: Double = Double(cx) / 63
    let y: Double = Double(cy) / 63
    return SIMD3<Double>(1.4 * x - 0.2, 1.2 * y - 0.1, 0.5 * x + 0.5 * y + 0.001 * Double(cx * cy))
}

@Suite struct ParityTablesTests {
    @Test func byteClampsAndRounds() {
        #expect(ParityGrid.byte(-0.5) == 0)
        #expect(ParityGrid.byte(0) == 0)
        #expect(ParityGrid.byte(1) == 255)
        #expect(ParityGrid.byte(3) == 255)
        #expect(ParityGrid.byte(0.5) == 128, "127.5 rounds half away from zero")
        #expect(ParityGrid.byte(1.0 / 255) == 1)
        for k in 0...255 {
            #expect(ParityGrid.byte(Double(k) / 255) == k, "k = \(k)")
        }
    }

    @Test func tableEqualsTheCopiesCellForCell() {
        let grid: Int = ParityGrid.side
        let shared: [SIMD3<Int>] = ParityGrid.expectedTable(grid: grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
            sweep(cx, cy)
        }
        let copied: [SIMD3<Int>] = copiedTable(grid: grid, sweep)
        #expect(shared.count == grid * grid)
        #expect(shared == copied, "the shared table equals the games' loop")
        #expect(shared[0] == SIMD3<Int>(0, 0, 0), "cell (0, 0) is clamped low")
        #expect(shared[63] == SIMD3<Int>(255, 0, 128), "cell (63, 0): red clamped high, blue 127.5 rounded up")
        #expect(shared[63 * grid] == SIMD3<Int>(0, 255, 128), "cell (0, 63) is row 63")
    }

    @Test func tableVisitsRowsInOrder() {
        var visits: [Int] = []
        let table: [SIMD3<Int>] = ParityGrid.expectedTable(grid: 3) { (cx: Int, cy: Int) -> SIMD3<Double> in
            visits.append(cy * 3 + cx)
            return SIMD3<Double>(Double(cx) / 255, Double(cy) / 255, 0)
        }
        var order: [Int] = []
        for index in 0..<9 { order.append(index) }
        #expect(visits == order, "cy outer, cx inner")
        #expect(table[5] == SIMD3<Int>(2, 1, 0), "index cy · grid + cx")
        #expect(ParityGrid.expectedTable(grid: 0) { (_: Int, _: Int) -> SIMD3<Double> in .zero }.isEmpty)
    }

    @Test func preambleEqualsBothSpellingsOfTheCopies() {
        let grid: Int = ParityGrid.side
        // Harmonic Helix's spelling: plain Swift interpolation of the Doubles.
        let halfPi: Double = Double.pi / 2
        let plain: String = """
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            float a = \(halfPi) * cell.x / 63.0;
            float b = \(halfPi) * cell.y / 63.0;
            vec3 n = vec3(sin(a), 0.0, cos(a));
            vec3 v = vec3(0.0, sin(b), cos(b));

        """
        // The other games' spelling, written out as GLSLLiteral.float renders it.
        let literal: String = "uniform vec2 u_resolution;\nout vec4 color;\nvoid main() {\n"
            + "    vec2 cell = floor(gl_FragCoord.xy * 64.0 / u_resolution);\n"
            + "    float a = 1.5707963267948966 * cell.x / 63.0;\n"
            + "    float b = 1.5707963267948966 * cell.y / 63.0;\n"
            + "    vec3 n = vec3(sin(a), 0.0, cos(a));\n"
            + "    vec3 v = vec3(0.0, sin(b), cos(b));\n"
        let shared: String = ParityGrid.glslCellPreamble(grid: grid)
        #expect(shared == plain, "equals the plain interpolation")
        #expect(shared == literal, "equals the GLSL literal text")
        #expect(Array(shared.utf8) == Array(literal.utf8), "byte for byte")
        #expect(shared.hasSuffix("cos(b));\n"), "ends with the view direction and a newline")
    }

    @Test func preambleWritesOtherGridsAsFloats() {
        #expect(ParityGrid.glslCellPreamble(grid: 32).contains("gl_FragCoord.xy * 32.0 / u_resolution"))
        #expect(ParityGrid.glslCellPreamble(grid: 1).contains("gl_FragCoord.xy * 1.0 / u_resolution"))
    }
}
