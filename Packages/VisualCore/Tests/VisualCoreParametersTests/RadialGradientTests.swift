// RadialGradientTests — feature R03-G05-05 T-R03G0505-003 (agent A) (research D1; contracts/look.md). The colour
// equals mix(inner, outer, clamp(q ÷ radius, 0, 1)^falloff) on a 16 × 16 grid of (q, falloff), gives inner at q = 0
// and outer at q ≥ radius, counts a non-finite q as 0, is monotone in q per channel when outer ≤ inner, refuses every
// out-of-range field naming the first one in the order inner r g b, outer r g b, radius, falloff, and carries the
// Float values in its uniforms.
import Foundation
import Testing
@testable import VisualCoreParameters

/// The inner colour of the tests (every channel distinct).
private let innerColor: SIMD3<Double> = SIMD3<Double>(0.9, 0.1, 0.5)
/// The outer colour of the tests.
private let outerColor: SIMD3<Double> = SIMD3<Double>(0.05, 0.8, 0.2)

/// The formula computed independently: the clamp written with if-statements and the blend as a weighted sum.
private func expectedColor(inner: SIMD3<Double>, outer: SIMD3<Double>, radius: Double, falloff: Double,
                           q: Double) -> SIMD3<Double> {
    var base: Double = q / radius
    if base < 0 { base = 0 }
    if base > 1 { base = 1 }
    let t: Double = pow(base, falloff)
    return inner * (1 - t) + outer * t
}

/// A refused construction's error, or nil when it was accepted.
private func refusal(inner: SIMD3<Double> = innerColor, outer: SIMD3<Double> = outerColor, radius: Double = 1,
                     falloff: Double = 1.5) -> RadialGradientError? {
    do throws(RadialGradientError) {
        _ = try RadialGradient(inner: inner, outer: outer, radius: radius, falloff: falloff)
        return nil
    } catch {
        return error
    }
}

/// The field a refusal names, or nil when there was none.
private func refusedField(_ error: RadialGradientError?) -> String? {
    guard case .range(let field, _)? = error else { return nil }
    return field
}

@Test func radialGradientMatchesFormulaOnGrid() throws {
    for radius in [0.5, 1, 2.75] {
        for j in 0..<16 {
            let falloff: Double = 0.25 + 3.75 * Double(j) / 15
            let g: RadialGradient = try RadialGradient(inner: innerColor, outer: outerColor, radius: radius,
                                                       falloff: falloff)
            for i in 0..<16 {
                let q: Double = -0.2 + 1.6 * radius * Double(i) / 15
                let got: SIMD3<Double> = g.color(at: q)
                let want: SIMD3<Double> = expectedColor(inner: innerColor, outer: outerColor, radius: radius,
                                                        falloff: falloff, q: q)
                for c in 0..<3 {
                    #expect(abs(got[c] - want[c]) <= 1e-12, "radius \(radius) falloff \(falloff) q \(q) c \(c)")
                }
            }
        }
    }
}

@Test func radialGradientEndsAreInnerAndOuter() throws {
    for falloff in [0.25, 1, 1.5, 4] {
        let g: RadialGradient = try RadialGradient(inner: innerColor, outer: outerColor, radius: 1.25,
                                                   falloff: falloff)
        #expect(g.color(at: 0) == innerColor)
        #expect(g.color(at: -3) == innerColor)
        for q in [1.25, 1.5, 10, Double.greatestFiniteMagnitude] {
            let c: SIMD3<Double> = g.color(at: q)
            for k in 0..<3 { #expect(abs(c[k] - outerColor[k]) <= 1e-12, "falloff \(falloff) q \(q)") }
        }
    }
}

@Test func radialGradientCountsNonFiniteDistanceAsZero() throws {
    let g: RadialGradient = try RadialGradient(inner: innerColor, outer: outerColor, radius: 1, falloff: 1.5)
    #expect(g.color(at: .nan) == g.color(at: 0))
    #expect(g.color(at: .infinity) == g.color(at: 0))
    #expect(g.color(at: -.infinity) == g.color(at: 0))
    #expect(g.color(at: .nan) == innerColor)
}

@Test func radialGradientIsMonotoneWhenOuterIsDarker() throws {
    let inner: SIMD3<Double> = SIMD3<Double>(0.030, 0.020, 0.045)
    let outer: SIMD3<Double> = SIMD3<Double>(0.004, 0.003, 0.008)
    for falloff in [0.25, 1, 1.5, 4] {
        let g: RadialGradient = try RadialGradient(inner: inner, outer: outer, radius: 1, falloff: falloff)
        var previous: SIMD3<Double> = g.color(at: 0)
        for i in 1...64 {
            let next: SIMD3<Double> = g.color(at: 1.5 * Double(i) / 64)
            for c in 0..<3 { #expect(next[c] <= previous[c], "falloff \(falloff) step \(i) c \(c)") }
            previous = next
        }
    }
}

@Test func radialGradientRefusesEachFieldInOrder() {
    #expect(refusal() == nil)
    #expect(refusal(inner: SIMD3<Double>(0, 0, 0), outer: SIMD3<Double>(1, 1, 1)) == nil)
    let names: [String] = ["r", "g", "b"]
    for c in 0..<3 {
        for bad in [Double.nan, -0.01, 1.01, Double.infinity] {
            var inner: SIMD3<Double> = innerColor
            inner[c] = bad
            var outer: SIMD3<Double> = outerColor
            outer[c] = bad
            if case .range(let field, let value)? = refusal(inner: inner) {
                #expect(field == "inner.\(names[c])")
                #expect(value == bad || (value.isNaN && bad.isNaN))
            } else {
                Issue.record("inner.\(names[c]) = \(bad) accepted")
            }
            #expect(refusedField(refusal(outer: outer)) == "outer.\(names[c])")
        }
    }
    for bad in [0, -1, Double.nan, Double.infinity] {
        #expect(refusedField(refusal(radius: bad)) == "radius")
        #expect(refusedField(refusal(falloff: bad)) == "falloff")
    }
    // The first refused field wins: inner before outer, outer before radius, radius before falloff.
    #expect(refusal(inner: SIMD3<Double>(0.5, 2, -1), outer: SIMD3<Double>(-1, 0, 0), radius: 0, falloff: 0)
            == .range(field: "inner.g", value: 2))
    #expect(refusal(outer: SIMD3<Double>(0.5, 0.5, 3), radius: -2, falloff: 0) == .range(field: "outer.b", value: 3))
    #expect(refusal(radius: -2, falloff: 0) == .range(field: "radius", value: -2))
    #expect(refusal(falloff: -0.5) == .range(field: "falloff", value: -0.5))
}

@Test func radialGradientUniformsCarryFloatValues() throws {
    let g: RadialGradient = try RadialGradient(inner: innerColor, outer: outerColor, radius: 1.25, falloff: 1.5)
    let u: (inner: SIMD3<Float>, outer: SIMD3<Float>, shape: SIMD2<Float>) = g.uniforms
    #expect(u.inner == SIMD3<Float>(0.9, 0.1, 0.5))
    #expect(u.outer == SIMD3<Float>(0.05, 0.8, 0.2))
    #expect(u.shape == SIMD2<Float>(1.25, 1.5))
}
