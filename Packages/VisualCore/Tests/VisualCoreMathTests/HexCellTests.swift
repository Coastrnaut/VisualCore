// HexCellTests — feature R03-G25-01 T-R03G2501-002 (contract
// specs/r03-g25-01-domain-rules-normalized-action-cont/contracts/geode-locksmith-core.md §Shared).
// The shared axial cell lifted from Snowflake Foundry: its text, the row-major `<` (a list shuffled by a linear
// congruential sequence, seed 1, sorted back), the sixth-turn chain of 2.-1, rotated(by:) for −7 … 13 against that
// many single turns, distance, the direction table, the neighbours of 0.0, ring(0 … 3) and ring(−1), turns keeping
// the distance, and the Codable keys q and r. Every literal comes from the Python model of the gate (ring_cells, rot,
// ct). Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath

@Suite struct HexCellTests {
    /// Linear congruential sequence: x = x · 6364136223846793005 + 1442695040888963407 (wrapping), next value
    /// (x >> 33) mod bound.
    private struct LCG {
        var state: UInt64
        init(seed: UInt64) { state = seed }
        mutating func next(below bound: Int) -> Int {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Int((state >> 33) % UInt64(bound))
        }
    }

    /// The cells joined by spaces as their texts.
    private static func texts(_ cells: [HexCell]) -> String {
        var parts: [String] = []
        for cell in cells { parts.append(cell.text) }
        return parts.joined(separator: " ")
    }

    /// The cell turned `count` single turns (count ≥ 0).
    private static func singleTurns(_ cell: HexCell, _ count: Int) -> HexCell {
        var turned: HexCell = cell
        for _ in 0..<count { turned = turned.rotated() }
        return turned
    }

    /// The 19 cells of distance 0 … 2 in row-major order (model: rm of ring_cells(0 … 2)).
    private static let sortedSmall: String =
        "0.-2 1.-2 2.-2 -1.-1 0.-1 1.-1 2.-1 -2.0 -1.0 0.0 1.0 2.0 -2.1 -1.1 0.1 1.1 -2.2 -1.2 0.2"

    /// Those cells after a Fisher–Yates shuffle (i from 18 down to 1, j = next(below: i + 1)) with seed 1 (model).
    private static let shuffledSmall: String =
        "-1.0 -2.0 -1.1 -2.2 0.1 0.-2 0.-1 2.-2 -1.2 1.1 -2.1 1.0 2.0 1.-2 0.0 2.-1 1.-1 0.2 -1.-1"

    /// ring(1) and ring(2) (model ring_cells).
    private static let ringOne: String = "0.-1 1.-1 -1.0 1.0 -1.1 0.1"
    private static let ringTwo: String = "0.-2 1.-2 2.-2 -1.-1 2.-1 -2.0 2.0 -2.1 1.1 -2.2 -1.2 0.2"

    /// ring(3) (model ring_cells(3)).
    private static let ringThree: String =
        "0.-3 1.-3 2.-3 3.-3 -1.-2 3.-2 -2.-1 3.-1 -3.0 3.0 -3.1 2.1 -3.2 1.2 -3.3 -2.3 -1.3 0.3"

    /// The direction table (model RING).
    private static let directionTable: [HexCell] = [
        HexCell(q: 1, r: 0), HexCell(q: 0, r: 1), HexCell(q: -1, r: 1),
        HexCell(q: -1, r: 0), HexCell(q: 0, r: -1), HexCell(q: 1, r: -1),
    ]

    @Test func textIsQDotR() {
        #expect(HexCell(q: 1, r: -2).text == "1.-2")
        #expect(HexCell(q: 0, r: 0).text == "0.0")
        #expect(HexCell.origin == HexCell(q: 0, r: 0))
    }

    @Test func lessThanIsRowMajorOnAShuffledList() {
        var cells: [HexCell] = []
        for radius in 0...2 { cells.append(contentsOf: HexCell.ring(radius)) }
        cells.sort()
        var generator: LCG = LCG(seed: 1)
        var index: Int = cells.count - 1
        while index >= 1 {
            let other: Int = generator.next(below: index + 1)
            cells.swapAt(index, other)
            index -= 1
        }
        let shuffled: String = Self.texts(cells)
        #expect(shuffled == Self.shuffledSmall)
        let sorted: String = Self.texts(cells.sorted())
        #expect(sorted == Self.sortedSmall)
        #expect(HexCell(q: 5, r: -1) < HexCell(q: -5, r: 0))
        #expect(HexCell(q: -1, r: 0) < HexCell(q: 0, r: 0))
        #expect(!(HexCell(q: 0, r: 0) < HexCell(q: 0, r: 0)))
    }

    @Test func rotatedChainOfTwoMinusOne() {
        let expected: [String] = ["1.1", "-1.2", "-2.1", "-1.-1", "1.-2", "2.-1"]
        var cell: HexCell = HexCell(q: 2, r: -1)
        var chain: [String] = []
        for _ in 0..<6 {
            cell = cell.rotated()
            chain.append(cell.text)
        }
        #expect(chain == expected)
        #expect(cell == HexCell(q: 2, r: -1))
    }

    @Test func rotatedByEqualsSingleTurnsModuloSix() {
        var cells: [HexCell] = []
        for radius in 0...3 { cells.append(contentsOf: HexCell.ring(radius)) }
        for turns in -7...13 {
            let single: Int = ((turns % 6) + 6) % 6
            for cell in cells {
                let expected: HexCell = Self.singleTurns(cell, single)
                #expect(cell.rotated(by: turns) == expected, "\(cell.text) turned \(turns)")
            }
        }
        // model rot((2, -1), t) for t = −7 and 13
        #expect(HexCell(q: 2, r: -1).rotated(by: -7).text == "1.-2")
        #expect(HexCell(q: 2, r: -1).rotated(by: 13).text == "1.1")
    }

    @Test func distanceFromOrigin() {
        #expect(HexCell(q: 0, r: 0).distance == 0)
        #expect(HexCell(q: 2, r: -1).distance == 2)
        #expect(HexCell(q: -3, r: 3).distance == 3)
    }

    @Test func directionsAndNeighboursOfOrigin() {
        #expect(HexCell.directions == Self.directionTable)
        #expect(HexCell.origin.neighbours() == Self.directionTable)
        // each direction is the previous one turned once (model rot((1, 0), t))
        for index in 1..<6 {
            #expect(HexCell.directions[index] == HexCell.directions[index - 1].rotated())
        }
    }

    @Test func ringsZeroToThreeAndNegative() {
        #expect(HexCell.ring(0) == [HexCell.origin])
        #expect(Self.texts(HexCell.ring(1)) == Self.ringOne)
        #expect(Self.texts(HexCell.ring(2)) == Self.ringTwo)
        let three: [HexCell] = HexCell.ring(3)
        #expect(three.count == 18)
        #expect(Self.texts(three) == Self.ringThree)
        #expect(three == three.sorted())
        for cell in three { #expect(cell.distance == 3) }
        #expect(HexCell.ring(-1).isEmpty)
    }

    @Test func turnsKeepTheDistance() {
        for radius in 0...3 {
            for cell in HexCell.ring(radius) {
                for turns in 0..<6 {
                    #expect(cell.rotated(by: turns).distance == radius, "\(cell.text) turned \(turns)")
                }
            }
        }
    }

    @Test func codableKeysAreQAndR() throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data: Data = try encoder.encode(HexCell(q: 1, r: -2))
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text == "{\"q\":1,\"r\":-2}")
        let reversed: Data = Data("{\"r\":-2,\"q\":1}".utf8)
        let decoded: HexCell = try JSONDecoder().decode(HexCell.self, from: reversed)
        #expect(decoded == HexCell(q: 1, r: -2))
    }
}
