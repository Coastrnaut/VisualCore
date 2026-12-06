// ParityHighlightTests — feature R03-G06-06 T-R03G0606-052 (agent Y): `ParityGrid.highlightReadback` on small
// in-memory frames, with every problem text and the PROBE line compared with the literal Harmonic Helix and Ripple
// Clockwork record and print today (written out by hand, byte for byte): "highlight-parity: leaked GPU objects",
// "<w> × <h> pixels, <n> bytes", "the highlight changes the twin on some cell", "every cell is compared",
// "max error <worst>/255" and "PROBE input-highlight-parity factor=1.3 max=<worst> raised=<raised>". No clock, no
// random source.
import Testing
import VisualCoreTestSupport

/// A `side` × `side` RGBA frame whose pixels hold the colour of their cell in a `grid` × `grid` table (row 0 first),
/// with `offset` added to the blue byte of pixel 0 (128 for the twins of these tests).
private func highlightFrame(side: Int, grid: Int, table: [SIMD3<Int>], offset: Int = 0) -> [UInt8] {
    var pixels: [UInt8] = []
    pixels.reserveCapacity(side * side * 4)
    for y in 0..<side {
        for x in 0..<side {
            let cell: Int = (y * grid / side) * grid + (x * grid / side)
            let colour: SIMD3<Int> = table[cell]
            pixels.append(UInt8(colour.x))
            pixels.append(UInt8(colour.y))
            pixels.append(UInt8(colour.z))
            pixels.append(255)
        }
    }
    pixels[2] = UInt8(Int(pixels[2]) + offset)
    return pixels
}

/// The highlighted twin of the tests: the normal's z and the viewer's y, as a grey-free colour.
private func litTwin(_ n: SIMD3<Double>, _ v: SIMD3<Double>) -> SIMD3<Double> {
    SIMD3<Double>(n.z, v.y, 0.5)
}

/// The plain twin of the tests: the lit twin except for the blue channel when the normal has turned.
private func plainTwin(_ n: SIMD3<Double>, _ v: SIMD3<Double>) -> SIMD3<Double> {
    SIMD3<Double>(n.z, v.y, n.x > 0 ? 0.25 : 0.5)
}

/// The expected bytes of `litTwin` on a `grid` × `grid` grid of the shared angles.
private func litTable(grid: Int) -> [SIMD3<Int>] {
    ParityGrid.expectedTable(grid: grid) { (cx: Int, cy: Int) -> SIMD3<Double> in
        litTwin(ParityGrid.normal(cx), ParityGrid.toViewer(cy))
    }
}

@Suite struct ParityHighlightTests {
    @Test func anExactGridPrintsItsProbeAndCountsRaisedCells() {
        let table: [SIMD3<Int>] = litTable(grid: 2)
        var logged: [String] = []
        let result: (worst: Int?, raised: Int, problems: [String]) = ParityGrid.highlightReadback(
            leaked: 0, pixels: highlightFrame(side: 4, grid: 2, table: table), width: 4, height: 4, grid: 2,
            tolerance: 2, probe: "input-highlight-parity factor=\(1.3)", lit: litTwin, plain: plainTwin,
            log: { logged.append($0) })
        #expect(result.worst == 0)
        #expect(result.raised == 2, "column 1 of both rows turns the normal")
        #expect(result.problems.isEmpty, "\(result.problems)")
        #expect(logged == ["PROBE input-highlight-parity factor=1.3 max=0 raised=2"])
    }

    @Test func aLeakAnUnraisedTwinAndAnErrorAreNamed() {
        let table: [SIMD3<Int>] = litTable(grid: 2)
        var logged: [String] = []
        let result: (worst: Int?, raised: Int, problems: [String]) = ParityGrid.highlightReadback(
            leaked: 1, pixels: highlightFrame(side: 4, grid: 2, table: table, offset: 3), width: 4, height: 4,
            grid: 2, tolerance: 2, probe: "input-highlight-parity gain=\(0.5)", lit: litTwin, plain: litTwin,
            log: { logged.append($0) })
        #expect(result.worst == 3 && result.raised == 0)
        let expected: [String] = ["highlight-parity: leaked GPU objects",
                                  "the highlight changes the twin on some cell", "max error 3/255"]
        #expect(result.problems == expected)
        #expect(logged == ["PROBE input-highlight-parity gain=0.5 max=3 raised=0"])
    }

    @Test func anUncoveredFrameStopsBeforeTheTable() {
        var logged: [String] = []
        var calls: Int = 0
        let result: (worst: Int?, raised: Int, problems: [String]) = ParityGrid.highlightReadback(
            leaked: 0, pixels: [0, 0, 0, 255], width: 1, height: 1, grid: 2, tolerance: 2, probe: "p",
            lit: { (n: SIMD3<Double>, v: SIMD3<Double>) -> SIMD3<Double> in
                calls += 1
                return litTwin(n, v)
            }, plain: plainTwin, log: { logged.append($0) })
        #expect(result.worst == nil && result.raised == 0)
        #expect(result.problems == ["1 × 1 pixels, 4 bytes"])
        #expect(calls == 0, "no table is built")
        #expect(logged.isEmpty)
    }

    @Test func customAnglesReachTheTwins() {
        let flat: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let table: [SIMD3<Int>] = [SIMD3<Int>](repeating: SIMD3<Int>(255, 0, 128), count: 4)
        var logged: [String] = []
        let result: (worst: Int?, raised: Int, problems: [String]) = ParityGrid.highlightReadback(
            leaked: 0, pixels: highlightFrame(side: 2, grid: 2, table: table), width: 2, height: 2, grid: 2,
            tolerance: 0, probe: "q", lit: litTwin, plain: plainTwin,
            normal: { (_: Int) -> SIMD3<Double> in flat }, toViewer: { (_: Int) -> SIMD3<Double> in flat },
            log: { logged.append($0) })
        #expect(result.worst == 0 && result.raised == 0)
        #expect(result.problems == ["the highlight changes the twin on some cell"])
        #expect(logged == ["PROBE q max=0 raised=0"])
    }
}
