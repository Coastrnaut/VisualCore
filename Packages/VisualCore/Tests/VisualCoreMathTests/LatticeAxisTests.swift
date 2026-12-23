// LatticeAxisTests — feature R03-G17-01 T-R03G1701-003 (contract
// specs/r03-g17-01-domain-rules-normalized-action-cont/contracts/photon-orchard-core.md, section "VisualCoreMath").
// The six lattice axes against literal data written here: raw values 0 … 5 in the order +x, +y, +z, −x, −y, −z, the
// unit triples, the opposite (r + 3) mod 6 with the negated unit, turns against ((r + d) mod 6 + 6) mod 6 for every
// axis and d in −13 … 13, the ASCII names and the Codable raw value. Expected values never come from LatticeAxis.
// Explicit types and plain loops (CI type-check rule); short and fast.
import Foundation
import Testing
import VisualCoreMath

@Suite struct LatticeAxisTests {
    /// The unit triples in raw-value order, written literally.
    private static let units: [[Int]] = [[1, 0, 0], [0, 1, 0], [0, 0, 1], [-1, 0, 0], [0, -1, 0], [0, 0, -1]]

    /// The names in raw-value order, written literally.
    private static let names: [String] = ["+x", "+y", "+z", "-x", "-y", "-z"]

    /// The axis of raw value `raw`, which the caller keeps in 0 … 5.
    private static func axis(_ raw: Int) throws -> LatticeAxis {
        try #require(LatticeAxis(rawValue: raw))
    }

    /// The point as a literal triple.
    private static func triple(_ point: GridPoint) -> [Int] {
        [point.x, point.y, point.z]
    }

    @Test func sixCasesInOrderWithRawValuesZeroToFive() throws {
        let cases: [LatticeAxis] = [.plusX, .plusY, .plusZ, .minusX, .minusY, .minusZ]
        #expect(LatticeAxis.allCases == cases)
        for index in 0..<cases.count {
            #expect(cases[index].rawValue == index, "case \(index)")
        }
        #expect(LatticeAxis(rawValue: -1) == nil)
        #expect(LatticeAxis(rawValue: 6) == nil)
    }

    @Test func unitsAreTheLiteralTriples() throws {
        for raw in 0..<6 {
            let axis: LatticeAxis = try Self.axis(raw)
            #expect(Self.triple(axis.unit) == Self.units[raw], "axis \(raw)")
        }
    }

    @Test func oppositeIsThreeRoundTheRingWithTheNegatedUnit() throws {
        for raw in 0..<6 {
            let axis: LatticeAxis = try Self.axis(raw)
            let expectedRaw: Int = (raw + 3) % 6
            #expect(axis.opposite.rawValue == expectedRaw, "axis \(raw)")
            let negated: [Int] = [-Self.units[raw][0], -Self.units[raw][1], -Self.units[raw][2]]
            #expect(Self.triple(axis.opposite.unit) == negated, "axis \(raw)")
            #expect(axis.opposite.opposite == axis, "axis \(raw)")
            #expect(axis.opposite != axis, "axis \(raw)")
        }
    }

    @Test func turnsWrapRoundTheRingOfSix() throws {
        #expect(LatticeAxis.minusZ.turned(by: 1) == .plusX)
        #expect(LatticeAxis.plusX.turned(by: -1) == .minusZ)
        var cases: Int = 0
        for raw in 0..<6 {
            let axis: LatticeAxis = try Self.axis(raw)
            for direction in -13...13 {
                let expected: Int = ((raw + direction) % 6 + 6) % 6
                #expect(axis.turned(by: direction).rawValue == expected, "axis \(raw) direction \(direction)")
                cases += 1
            }
            #expect(axis.turned(by: 0) == axis, "axis \(raw)")
            #expect(axis.turned(by: 1).turned(by: -1) == axis, "axis \(raw)")
        }
        #expect(cases == 162)
    }

    @Test func namesAreAscii() throws {
        for raw in 0..<6 {
            let axis: LatticeAxis = try Self.axis(raw)
            #expect(axis.name == Self.names[raw], "axis \(raw)")
            var ascii: Bool = true
            for scalar in axis.name.unicodeScalars where !scalar.isASCII { ascii = false }
            #expect(ascii, "axis \(raw)")
            #expect(axis.name.unicodeScalars.count == 2, "axis \(raw)")
        }
    }

    @Test func codableEncodesTheRawValue() throws {
        let encoder: JSONEncoder = JSONEncoder()
        let decoder: JSONDecoder = JSONDecoder()
        for raw in 0..<6 {
            let axis: LatticeAxis = try Self.axis(raw)
            let data: Data = try encoder.encode([axis])
            let text: String = String(decoding: data, as: UTF8.self)
            #expect(text == "[\(raw)]", "axis \(raw): \(text)")
            let decoded: [LatticeAxis] = try decoder.decode([LatticeAxis].self, from: Data("[\(raw)]".utf8))
            #expect(decoded == [axis], "axis \(raw) decoded")
        }
        #expect(throws: (any Error).self) {
            _ = try decoder.decode([LatticeAxis].self, from: Data("[6]".utf8))
        }
    }
}
