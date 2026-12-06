// HueWheelWrappingTests — feature R03-G06-05 T-R03G0605-036 (convergence round 2). HueWheel.linear(wrapping:): every
// integer hue in −25 … 25 gives exactly `linear(step:)` of its residue in 0 … 11 on Z₁₂; Int.min and Int.max do not
// trap and give the colours of their residues (2⁶³ ≡ 8 mod 12, so Int.min ≡ 4 and Int.max ≡ 7). Pure CPU; explicit
// types, plain loops.
import Testing
@testable import VisualCoreParameters

/// The integer hue colour of a hue wheel, reduced into 0 … steps − 1.
@Suite struct HueWheelWrappingTests {
    @Test func integerHuesWrapOntoTheirResidue() {
        let wheel: HueWheel = HueWheel.z12
        for hue in -25...25 {
            let residue: Int = ((hue % 12) + 12) % 12
            let want: SIMD3<Double> = wheel.linear(step: Double(residue))
            #expect(wheel.linear(wrapping: hue) == want, "hue \(hue)")
        }
    }

    @Test func wholeTurnsGiveTheSameColour() {
        let wheel: HueWheel = HueWheel.z12
        for hue in 0..<12 {
            let base: SIMD3<Double> = wheel.linear(wrapping: hue)
            #expect(wheel.linear(wrapping: hue + 12) == base, "hue \(hue) + 12")
            #expect(wheel.linear(wrapping: hue - 24) == base, "hue \(hue) − 24")
        }
    }

    @Test func extremeIntegersDoNotTrap() {
        let wheel: HueWheel = HueWheel.z12
        let low: SIMD3<Double> = wheel.linear(wrapping: Int.min)
        let high: SIMD3<Double> = wheel.linear(wrapping: Int.max)
        #expect(low == wheel.linear(step: 4))
        #expect(high == wheel.linear(step: 7))
        let colours: [SIMD3<Double>] = [low, high]
        for colour in colours {
            for c in 0..<3 {
                #expect(colour[c].isFinite && colour[c] >= 0 && colour[c] <= 1, "channel \(c)")
            }
        }
    }
}
