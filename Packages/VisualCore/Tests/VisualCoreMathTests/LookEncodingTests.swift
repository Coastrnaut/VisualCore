// LookEncodingTests — feature R03-G04-05 T-R03G0405-002 (agent A) (research D1; contracts/look.md). Tests first for
// LookEncoding: number equals "%.17g" on a fixed set, non-finite spellings, bit-equal round trip, vector and line
// joining, digest of nothing and of two lines, lower-case hex. Test data uses explicit types and plain loops (CI
// type-check rule).
import Foundation
import Testing
import VisualCoreMath

@Suite struct LookEncodingTests {
    /// The fixed set of research D1: 0, −0, 1, 0.1, 1e-300, 1e300, π, −2.5, 0.55.
    private static let fixed: [Double] = [0, -0.0, 1, 0.1, 1e-300, 1e300, Double.pi, -2.5, 0.55]

    @Test func numberEqualsPercent17gOnTheFixedSet() {
        for value in Self.fixed {
            let expected: String = String(format: "%.17g", value)
            #expect(LookEncoding.number(value) == expected, "value \(value)")
        }
        #expect(LookEncoding.number(-0.0) == "-0")
        #expect(LookEncoding.number(0) == "0")
        #expect(LookEncoding.number(1) == "1")
        #expect(LookEncoding.number(-2.5) == "-2.5")
    }

    @Test func nonFiniteValuesHaveFixedSpellings() {
        #expect(LookEncoding.number(Double.nan) == "nan")
        #expect(LookEncoding.number(-Double.nan) == "nan")
        #expect(LookEncoding.number(Double.infinity) == "inf")
        #expect(LookEncoding.number(-Double.infinity) == "-inf")
    }

    @Test func finiteOutputParsesBackBitEqual() {
        var values: [Double] = Self.fixed
        values.append(Double.leastNonzeroMagnitude)
        values.append(Double.greatestFiniteMagnitude)
        values.append(1.0 / 3.0)
        values.append(-123_456.789)
        for value in values {
            let text: String = LookEncoding.number(value)
            let parsed: Double? = Double(text)
            #expect(parsed != nil, "text \(text)")
            if let parsed {
                #expect(parsed.bitPattern == value.bitPattern, "text \(text)")
            }
        }
    }

    @Test func vectorJoinsThreeNumbersByOneSpace() {
        let v: SIMD3<Double> = SIMD3<Double>(0.35, -0.45, 0.82)
        let expected: String = LookEncoding.number(0.35) + " " + LookEncoding.number(-0.45) + " "
            + LookEncoding.number(0.82)
        #expect(LookEncoding.vector(v) == expected)
        #expect(LookEncoding.vector(SIMD3<Double>(1, -0.0, 2)) == "1 -0 2")
        #expect(LookEncoding.vector(v).split(separator: " ", omittingEmptySubsequences: false).count == 3)
    }

    @Test func lineJoinsBySpaceAndEndsInOneLF() {
        #expect(LookEncoding.line(["a", "b"]) == "a b\n")
        #expect(LookEncoding.line(["only"]) == "only\n")
        #expect(LookEncoding.line([]) == "\n")
    }

    @Test func digestOfNothingIsTheEmptySHA256() {
        #expect(LookEncoding.digest([]) == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
    }

    @Test func digestOfTwoLinesHashesTheirConcatenatedUTF8() {
        let expected: String = StableHash.sha256Hex(Array("a\nb\n".utf8))
        #expect(LookEncoding.digest(["a\n", "b\n"]) == expected)
        let built: [String] = [LookEncoding.line(["a"]), LookEncoding.line(["b"])]
        #expect(LookEncoding.digest(built) == expected)
    }

    @Test func digestIsSixtyFourLowercaseHex() {
        let samples: [[String]] = [[], ["a\n", "b\n"], [LookEncoding.line(["ha-look", "1"])]]
        let hex: Set<Character> = Set("0123456789abcdef")
        for lines in samples {
            let d: String = LookEncoding.digest(lines)
            #expect(d.count == 64)
            var allHex: Bool = true
            for c in d where !hex.contains(c) { allHex = false }
            #expect(allHex, "digest \(d)")
        }
    }
}
