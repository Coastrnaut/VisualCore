// GridPointTests — feature R03-G04-01 T-R03G0401-003 (FR-R03G0401-005; research D3; analysis A1).
// The shared grid point encodes exactly as Harmonic Helix's and Ripple Clockwork's copies did (synthesized Codable,
// keys x, y, z, written with `.sortedKeys` as both games store it: the fixture literals are those bytes), its vector is
// exact up to 2⁵³, and `roundedQuotient` rounds ±0.5 away from zero and equals Helix's two helpers, copied here
// verbatim as references, on ±(0 … 2⁴⁸) at divisors 2³⁰, 3 and 7. Explicit types, plain loops, fixed values.
import Foundation
import Testing
@testable import VisualCoreMath

@Suite struct GridPointTests {
    /// `HarmonicHelixField.rounded(_:)` as committed: n / 2³⁰ rounded half away from zero.
    private static func helixRounded(_ n: Int64) -> Int64 {
        let half: Int64 = 1 << 29
        if n >= 0 { return (n + half) >> 30 }
        return -((-n + half) >> 30)
    }

    /// `HarmonicHelixCompiler.roundedQuotient(_:_:)` as committed: value / divisor (divisor > 0), half away from zero.
    private static func helixQuotient(_ value: Int, _ divisor: Int) -> Int {
        let magnitude: Int = (abs(value) * 2 + divisor) / (2 * divisor)
        return value < 0 ? -magnitude : magnitude
    }

    private static func encoded(_ point: GridPoint) throws -> String {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data: Data = try encoder.encode(point)
        return String(decoding: data, as: UTF8.self)
    }

    @Test func encodesAsTheGamesStoredBytes() throws {
        let points: [GridPoint] = [GridPoint(x: 1, y: -2, z: 3), GridPoint(x: 0, y: 0, z: 0),
                                   GridPoint(x: -1_000_000, y: 262_144, z: 997_983)]
        let fixtures: [String] = [#"{"x":1,"y":-2,"z":3}"#, #"{"x":0,"y":0,"z":0}"#,
                                  #"{"x":-1000000,"y":262144,"z":997983}"#]
        for index in 0..<points.count {
            let text: String = try Self.encoded(points[index])
            #expect(text == fixtures[index], "point \(index): \(text)")
            let decoded: GridPoint = try JSONDecoder().decode(GridPoint.self, from: Data(fixtures[index].utf8))
            #expect(decoded == points[index], "point \(index) decoded")
        }
        let reordered: GridPoint = try JSONDecoder().decode(GridPoint.self, from: Data(#"{"z":3,"x":1,"y":-2}"#.utf8))
        #expect(reordered == GridPoint(x: 1, y: -2, z: 3))
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(GridPoint.self, from: Data(#"{"x":1,"y":2}"#.utf8))
        }
    }

    @Test func vectorIsExact() {
        let limit: Int = 1 << 53
        let points: [GridPoint] = [GridPoint(x: limit, y: -limit, z: 7), GridPoint(x: -1_000_000, y: 0, z: 1_000_000),
                                   GridPoint(x: limit - 1, y: 1 - limit, z: -3)]
        for point in points {
            let v: Vec3 = point.vector
            #expect(Int(v.x) == point.x && Int(v.y) == point.y && Int(v.z) == point.z, "\(point)")
        }
        #expect(GridPoint(x: 3, y: -4, z: 5).vector == Vec3(3, -4, 5))
    }

    @Test func roundsHalfAwayFromZero() {
        let values: [Int64] = [1, 3, -1, -3, 5, -5, 0, 2, -2, 1 << 29, -(1 << 29), (1 << 29) - 1, -((1 << 29) - 1),
                               3 << 29, -(3 << 29), 3, 4, -4, 10, 11, -11]
        let divisors: [Int64] = [2, 2, 2, 2, 2, 2, 2, 2, 2, 1 << 30, 1 << 30, 1 << 30, 1 << 30,
                                 1 << 30, 1 << 30, 7, 7, 7, 7, 7, 7]
        let expected: [Int64] = [1, 2, -1, -2, 3, -3, 0, 1, -1, 1, -1, 0, 0, 2, -2, 0, 1, -1, 1, 2, -2]
        for index in 0..<values.count {
            let got: Int64 = GridPoint.roundedQuotient(values[index], divisors[index])
            #expect(got == expected[index], "\(values[index]) / \(divisors[index]) gave \(got)")
        }
        #expect(GridPoint.roundedQuotient(1, 3) == 0)
        #expect(GridPoint.roundedQuotient(2, 3) == 1)
        #expect(GridPoint.roundedQuotient(-2, 3) == -1)
        #expect(GridPoint.roundedQuotient(Int64.max, 1) == Int64.max)
        #expect(GridPoint.roundedQuotient(Int64.min, 2) == Int64.min / 2)
    }

    @Test func equalsHelixHelpersUpTo2To48() {
        var samples: [Int64] = [0]
        for exponent in 0...48 {
            let power: Int64 = Int64(1) << Int64(exponent)
            samples.append(power)
            samples.append(power - 1)
            if exponent < 48 { samples.append(power + 1) }
        }
        let divisors: [Int64] = [1 << 30, 3, 7]
        for divisor in divisors {
            // Values on and next to the half points m · d + d/2, for a spread of m up to 2⁴⁸ / d.
            let multiples: [Int64] = [0, 1, 2, 5, 1_000, (Int64(1) << 20) + 3, ((Int64(1) << 48) / divisor) - 1]
            for m in multiples {
                let centre: Int64 = m * divisor + divisor / 2
                samples.append(centre - 1)
                samples.append(centre)
                samples.append(centre + 1)
            }
        }
        let limit: Int64 = Int64(1) << 48
        var checked: Int = 0
        for magnitude in samples where magnitude <= limit {
            for sign in [Int64(1), Int64(-1)] {
                let value: Int64 = sign * magnitude
                let viaQ30: Int64 = GridPoint.roundedQuotient(value, 1 << 30)
                #expect(viaQ30 == Self.helixRounded(value), "\(value) / 2^30")
                #expect(viaQ30 == Int64(Self.helixQuotient(Int(value), 1 << 30)), "\(value) / 2^30 quotient")
                for divisor in [Int64(3), Int64(7)] {
                    let got: Int64 = GridPoint.roundedQuotient(value, divisor)
                    #expect(got == Int64(Self.helixQuotient(Int(value), Int(divisor))), "\(value) / \(divisor)")
                }
                checked += 1
            }
        }
        #expect(checked > 200)
    }
}
