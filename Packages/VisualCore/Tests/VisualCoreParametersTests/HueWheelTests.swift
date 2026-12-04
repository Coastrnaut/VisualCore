// HueWheelTests — feature R03-G03-05 T-R03G0305-004 (agent B) (FR-R03G0305-003; research D2; data-model.md
// §HueWheel). Refusals and bounds, the Z₁₂ fields, the angle wrap, channels in 0…1, constant OKLab lightness, the
// OKLCh hue on the angle, the distance of adjacent steps and the grey of a non-finite step.
import Foundation
import Testing
@testable import VisualCoreParameters

/// The refusal of `make`, or nil when it returns a wheel.
private func hueWheelRefusal(_ make: () throws(HueWheelError) -> HueWheel) -> HueWheelError? {
    do {
        _ = try make()
        return nil
    } catch {
        return error
    }
}

/// The distance of two angles on the circle, 0 … π.
private func wheelAngleDistance(_ a: Double, _ b: Double) -> Double {
    let d: Double = abs(a - b).truncatingRemainder(dividingBy: 2 * Double.pi)
    return min(d, 2 * Double.pi - d)
}

/// The Euclidean OKLab distance of two linear colours.
private func wheelDeltaE(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
    let d: SIMD3<Double> = PerceptualColor.oklab(fromLinear: a) - PerceptualColor.oklab(fromLinear: b)
    return (d * d).sum().squareRoot()
}

@Test func hueWheelRefusesStepCounts() {
    for steps in [1, 361, 0, -12] {
        #expect(hueWheelRefusal { () throws(HueWheelError) in try HueWheel(steps: steps) } == .steps(steps))
    }
    for steps in [2, 12, 360] {
        #expect(hueWheelRefusal { () throws(HueWheelError) in try HueWheel(steps: steps) } == nil)
    }
}

@Test func hueWheelRefusesLightnessAndChroma() {
    for value in [0.04, 0.96, -1.0] {
        let error: HueWheelError? = hueWheelRefusal { () throws(HueWheelError) in try HueWheel(lightness: value) }
        #expect(error == .range(field: "lightness", value: value))
    }
    for value in [-0.01, 0.38] {
        let error: HueWheelError? = hueWheelRefusal { () throws(HueWheelError) in try HueWheel(chroma: value) }
        #expect(error == .range(field: "chroma", value: value))
    }
    for value in [0.05, 0.95] {
        #expect(hueWheelRefusal { () throws(HueWheelError) in try HueWheel(lightness: value) } == nil)
    }
    for value in [0.0, 0.37] {
        #expect(hueWheelRefusal { () throws(HueWheelError) in try HueWheel(chroma: value) } == nil)
    }
}

@Test func hueWheelRefusesNonFiniteFields() {
    let bad: [Double] = [Double.nan, Double.infinity, -Double.infinity]
    for value in bad {
        let errors: [(String, HueWheelError?)] = [
            ("lightness", hueWheelRefusal { () throws(HueWheelError) in try HueWheel(lightness: value) }),
            ("chroma", hueWheelRefusal { () throws(HueWheelError) in try HueWheel(chroma: value) }),
            ("startDegrees", hueWheelRefusal { () throws(HueWheelError) in try HueWheel(startDegrees: value) }),
        ]
        for (field, error) in errors {
            guard case .range(let name, let got)? = error else {
                Issue.record("\(field) \(value): not refused as a range")
                continue
            }
            #expect(name == field)
            #expect(value.isNaN ? got.isNaN : got == value, "\(field)")
        }
    }
    #expect(hueWheelRefusal { () throws(HueWheelError) in try HueWheel(startDegrees: -720.5) } == nil)
}

@Test func hueWheelZ12Fields() throws {
    let wheel: HueWheel = HueWheel.z12
    #expect(wheel.steps == 12)
    #expect(wheel.lightness == 0.72)
    #expect(wheel.chroma == 0.13)
    #expect(wheel.startDegrees == 29)
    #expect(try HueWheel() == wheel)
    let u: SIMD4<Float> = wheel.uniforms
    #expect(u.x == 12 && u.y == Float(0.72) && u.z == Float(0.13))
    #expect(abs(Double(u.w) - 29 * Double.pi / 180) < 1e-6)
}

@Test func hueWheelAngleWraps() {
    let wheel: HueWheel = HueWheel.z12
    let start: Double = 29 * Double.pi / 180
    #expect(abs(wheel.angle(step: 0) - start) < 1e-12)
    #expect(wheel.angle(step: 12) == wheel.angle(step: 0))
    #expect(wheel.angle(step: 24) == wheel.angle(step: 0))
    #expect(wheel.angle(step: -1) == wheel.angle(step: 11))
    #expect(wheel.angle(step: -13) == wheel.angle(step: 11))
    let half: Double = wheel.angle(step: 0.5)
    #expect(wheelAngleDistance(half, start + Double.pi / 12) < 1e-12)
    #expect(wheelAngleDistance(half, wheel.angle(step: 0)) > 0.26)
    #expect(wheelAngleDistance(half, wheel.angle(step: 1)) > 0.26)
    #expect(wheel.angle(step: Double.nan) == wheel.angle(step: 0))
    #expect(wheel.angle(step: Double.infinity) == wheel.angle(step: 0))
    for k in 0..<12 {
        let expected: Double = start + 2 * Double.pi * Double(k) / 12
        #expect(wheelAngleDistance(wheel.angle(step: Double(k)), expected) < 1e-12, "step \(k)")
    }
    for i in 0..<480 {
        let a: Double = wheel.angle(step: -24 + Double(i) / 10)
        #expect(a >= 0 && a < 2 * Double.pi, "step index \(i)")
    }
}

@Test func hueWheelChannelsInUnitRange() {
    let wheel: HueWheel = HueWheel.z12
    var bad: Int = 0
    for i in 0..<4096 {
        let c: SIMD3<Double> = wheel.linear(step: -12 + 24 * Double(i) / 4096)
        for ch in 0..<3 where !(c[ch] >= 0 && c[ch] <= 1) { bad += 1 }
    }
    #expect(bad == 0)
}

@Test func hueWheelKeepsLightnessAndHue() {
    let wheel: HueWheel = HueWheel.z12
    for k in 0..<12 {
        let c: SIMD3<Double> = wheel.linear(step: Double(k))
        let lch: SIMD3<Double> = PerceptualColor.oklch(fromOklab: PerceptualColor.oklab(fromLinear: c))
        #expect(abs(lch.x - 0.72) < 1e-6, "lightness of step \(k)")
        #expect(lch.y <= 0.13 + 1e-9, "chroma of step \(k)")
        if lch.y > 1e-6 {
            #expect(wheelAngleDistance(lch.z, wheel.angle(step: Double(k))) < 1e-6, "hue of step \(k)")
        }
    }
}

@Test func hueWheelAdjacentStepsDiffer() {
    let wheel: HueWheel = HueWheel.z12
    var smallest: Double = Double.infinity
    for k in 0..<12 {
        smallest = min(smallest, wheelDeltaE(wheel.linear(step: Double(k)), wheel.linear(step: Double(k + 1))))
    }
    #expect(smallest >= 0.05, "smallest adjacent ΔE \(smallest)")
}

@Test func hueWheelNonFiniteStepIsGrey() throws {
    let wheel: HueWheel = HueWheel.z12
    let grey: SIMD3<Double> = try HueWheel(chroma: 0).linear(step: 3)
    for step in [Double.nan, Double.infinity, -Double.infinity] {
        let c: SIMD3<Double> = wheel.linear(step: step)
        #expect(c == grey, "step \(step)")
        #expect(abs(c.x - c.y) < 1e-6 && abs(c.y - c.z) < 1e-6, "step \(step)")
        #expect(abs(PerceptualColor.oklab(fromLinear: c).x - 0.72) < 1e-6, "step \(step)")
    }
}
