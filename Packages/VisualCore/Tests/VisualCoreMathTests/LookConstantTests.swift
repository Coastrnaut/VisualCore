// LookConstantTests — feature R03-G06-05 T-R03G0605-032 (convergence round 1). LookEncoding.constantsLine: an empty
// list gives "constants\n"; a colour and a scalar give the vector and number encodings in order, one space apart,
// ending in one LF; −0 and NaN keep the fixed spellings "-0" and "nan". Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath

/// The canonical constants line of a look (LookConstant, LookEncoding.constantsLine).
@Suite struct LookConstantTests {
    @Test func emptyListGivesTheBareField() {
        let empty: [LookConstant] = []
        #expect(LookEncoding.constantsLine(empty) == "constants\n")
    }

    @Test func colourAndScalarEncodeInOrder() {
        let colour: SIMD3<Double> = SIMD3<Double>(0.9, 0.1, 0.55)
        let scalar: Double = 2.5
        let constants: [LookConstant] = [.color(colour), .scalar(scalar)]
        let expected: String = "constants " + LookEncoding.vector(colour) + " " + LookEncoding.number(scalar) + "\n"
        #expect(LookEncoding.constantsLine(constants) == expected)
    }

    @Test func scalarThenColourKeepsTheGivenOrder() {
        let colour: SIMD3<Double> = SIMD3<Double>(0, 1, 0.25)
        let scalar: Double = 0.1
        let constants: [LookConstant] = [.scalar(scalar), .color(colour)]
        let expected: String = "constants " + LookEncoding.number(scalar) + " " + LookEncoding.vector(colour) + "\n"
        #expect(LookEncoding.constantsLine(constants) == expected)
    }

    @Test func negativeZeroAndNaNKeepTheirSpellings() {
        let constants: [LookConstant] = [.scalar(-0.0), .scalar(Double.nan)]
        #expect(LookEncoding.constantsLine(constants) == "constants -0 nan\n")
    }

    @Test func lineIsDeterministic() {
        let constants: [LookConstant] = [.color(SIMD3<Double>(0.3, 0.6, 0.9)), .scalar(16)]
        let first: String = LookEncoding.constantsLine(constants)
        for _ in 0..<3 {
            #expect(LookEncoding.constantsLine(constants) == first)
        }
    }
}
