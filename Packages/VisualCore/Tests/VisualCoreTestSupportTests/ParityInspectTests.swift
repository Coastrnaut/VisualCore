// ParityInspectTests — feature R03-G05-09 T-R03G0509-003 (agent G) (research D9, lift M2): `ParityGrid.inspect` on
// small in-memory frames, with every problem text and every PROBE line compared with the literal Harmonic Archipelago,
// Prism Symphony, Ripple Clockwork and Harmonic Helix record and print today (written out by hand, byte for byte):
// "<name>: <issues>", "<name>: <w> × <h> pixels, <n> bytes", "<name>: every cell is compared", "<name>: max error
// <worst>/255" and "PROBE look-parity|parity-grid|golden-parity … <worst>". No clock, no random source.
import Testing
import VisualCoreTestSupport

/// A `side` × `side` RGBA frame whose pixels hold the colour of their cell in a `grid` × `grid` table (row 0 first),
/// with `offset` added to the red byte of pixel 0.
private func frame(side: Int, grid: Int, table: [SIMD3<Int>], offset: Int = 0) -> [UInt8] {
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
    pixels[0] = UInt8(Int(pixels[0]) + offset)
    return pixels
}

/// A 2 × 2 table of distinct colours.
private let table: [SIMD3<Int>] = [SIMD3<Int>(10, 20, 30), SIMD3<Int>(40, 50, 60), SIMD3<Int>(70, 80, 90),
                                   SIMD3<Int>(100, 110, 120)]

@Suite struct ParityInspectTests {
    @Test func anExactGridPrintsItsProbeAndPasses() {
        let pixels: [UInt8] = frame(side: 4, grid: 2, table: table)
        let probes: [String] = ["look-parity island", "parity-grid prism t3", "golden-parity sheet t0"]
        let printed: [String] = ["PROBE look-parity island 0", "PROBE parity-grid prism t3 0",
                                 "PROBE golden-parity sheet t0 0"]
        for index in 0..<probes.count {
            var logged: [String] = []
            let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
                pixels: pixels, width: 4, height: 4, grid: 2, expected: table, tolerance: 2, name: "island",
                probe: probes[index], log: { logged.append($0) })
            #expect(result.worst == 0)
            #expect(result.problems.isEmpty, "\(result.problems)")
            #expect(logged == [printed[index]])
        }
    }

    @Test func anErrorAboveTheBoundIsNamed() {
        var logged: [String] = []
        let within: (worst: Int?, problems: [String]) = ParityGrid.inspect(
            pixels: frame(side: 4, grid: 2, table: table, offset: 2), width: 4, height: 4, grid: 2, expected: table,
            tolerance: 2, name: "membrane-t1", probe: "look-parity membrane-t1", log: { logged.append($0) })
        #expect(within.worst == 2 && within.problems.isEmpty)
        let over: (worst: Int?, problems: [String]) = ParityGrid.inspect(
            pixels: frame(side: 4, grid: 2, table: table, offset: 3), width: 4, height: 4, grid: 2, expected: table,
            tolerance: 2, name: "membrane-t1", probe: "look-parity membrane-t1", log: { logged.append($0) })
        #expect(over.worst == 3)
        #expect(over.problems == ["membrane-t1: max error 3/255"])
        #expect(logged == ["PROBE look-parity membrane-t1 2", "PROBE look-parity membrane-t1 3"])
    }

    @Test func anUncoveredFrameStopsBeforeTheTable() {
        var pixels: [UInt8] = frame(side: 4, grid: 2, table: table)
        pixels.removeLast(4)
        var tables: Int = 0
        var logged: [String] = []
        func counted() -> [SIMD3<Int>] {
            tables += 1
            return table
        }
        let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
            pixels: pixels, width: 4, height: 4, grid: 2, expected: counted(), tolerance: 2, name: "stone",
            probe: "look-parity stone", log: { logged.append($0) })
        #expect(result.worst == nil)
        #expect(result.problems == ["stone: 4 × 4 pixels, 60 bytes"])
        #expect(tables == 0, "the twin table is not computed for an uncovered frame")
        #expect(logged.isEmpty, "no probe line for an uncovered frame")
    }

    @Test func drawIssuesComeFirst() {
        var logged: [String] = []
        let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
            pixels: frame(side: 4, grid: 2, table: table, offset: 5), width: 4, height: 4, grid: 2, expected: table,
            tolerance: 2, name: "storm", probe: "look-parity storm", issues: ["glGetError 0x0502"],
            log: { logged.append($0) })
        #expect(result.worst == 5)
        #expect(result.problems == ["storm: [\"glGetError 0x0502\"]", "storm: max error 5/255"])
        #expect(logged == ["PROBE look-parity storm 5"])
    }

    @Test func aShortTableIsNamedAsNotEveryCell() {
        var logged: [String] = []
        let short: [SIMD3<Int>] = [table[0], table[1]]
        let result: (worst: Int?, problems: [String]) = ParityGrid.inspect(
            pixels: frame(side: 4, grid: 2, table: table), width: 4, height: 4, grid: 2, expected: short,
            tolerance: 2, name: "ring t2", probe: "golden-parity ring t2", log: { logged.append($0) })
        #expect(result.worst == 0)
        #expect(result.problems == ["ring t2: every cell is compared"])
        #expect(logged == ["PROBE golden-parity ring t2 0"])
    }

    @Test func theTextsAreTheGames() {
        #expect(ParityGrid.issuesProblem(name: "a", issues: ["x", "y"]) == "a: [\"x\", \"y\"]")
        #expect(ParityGrid.coverageProblem(name: "a", width: 0, height: 64, bytes: 0) == "a: 0 × 64 pixels, 0 bytes")
        #expect(ParityGrid.cellsProblem(name: "a") == "a: every cell is compared")
        #expect(ParityGrid.toleranceProblem(name: "a", worst: 7) == "a: max error 7/255")
        #expect(ParityGrid.probeLine("look-parity a", worst: 7) == "PROBE look-parity a 7")
    }
}
