// RadialGradientPrefixTests — feature R03-G06-05 T-R03G0605-045 (convergence round 3; T-R03G0605-043).
// RadialGradientError.prefixed: the default prefix is RadialGradientError.lookPrefix = "backdrop."; a custom prefix
// (including the empty one) is put in front of the field; the value is kept bit-equal and a NaN stays NaN; a real
// refusal of RadialGradient(inner:outer:radius:falloff:) with inner.r = 2 prefixes to "backdrop.inner.r", a radius of
// 0 to "backdrop.radius" and a NaN falloff to "backdrop.falloff". Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreParameters

/// The refusal of a gradient built from the arguments, or nil when it was accepted.
private func refusal(inner: SIMD3<Double>, outer: SIMD3<Double>, radius: Double,
                     falloff: Double) -> RadialGradientError? {
    do throws(RadialGradientError) {
        _ = try RadialGradient(inner: inner, outer: outer, radius: radius, falloff: falloff)
        return nil
    } catch {
        return error
    }
}

/// The look prefix of a backdrop refusal (RadialGradientError.prefixed(_:) and lookPrefix).
@Suite struct RadialGradientPrefixTests {
    @Test func lookPrefixIsBackdropDot() {
        #expect(RadialGradientError.lookPrefix == "backdrop.")
    }

    @Test func defaultPrefixIsTheLookPrefix() {
        let fields: [String] = ["inner.r", "inner.g", "inner.b", "outer.r", "outer.g", "outer.b", "radius", "falloff"]
        for field in fields {
            let error: RadialGradientError = .range(field: field, value: 1.5)
            let result: (field: String, value: Double) = error.prefixed()
            #expect(result.field == "backdrop." + field)
            #expect(result.value.bitPattern == Double(1.5).bitPattern)
        }
    }

    @Test func customPrefixIsPutInFront() {
        let error: RadialGradientError = .range(field: "outer.g", value: -0.25)
        let prefixes: [String] = ["", "look.", "sky/", "backdrop"]
        for prefix in prefixes {
            let result: (field: String, value: Double) = error.prefixed(prefix)
            #expect(result.field == prefix + "outer.g", "prefix \(prefix)")
            #expect(result.value == -0.25, "prefix \(prefix)")
        }
    }

    @Test func nanValueStaysNaN() {
        let error: RadialGradientError = .range(field: "falloff", value: Double.nan)
        let result: (field: String, value: Double) = error.prefixed()
        #expect(result.field == "backdrop.falloff")
        #expect(result.value.isNaN)
    }

    @Test func realRefusalsArePrefixed() {
        let grey: SIMD3<Double> = SIMD3<Double>(0.5, 0.5, 0.5)
        let innerRed: RadialGradientError? = refusal(inner: SIMD3<Double>(2, 0.5, 0.5), outer: grey, radius: 1,
                                                     falloff: 1)
        #expect(innerRed?.prefixed().field == "backdrop.inner.r")
        #expect(innerRed?.prefixed().value == 2)
        let radius: RadialGradientError? = refusal(inner: grey, outer: grey, radius: 0, falloff: 1)
        #expect(radius?.prefixed().field == "backdrop.radius")
        #expect(radius?.prefixed().value == 0)
        let falloff: RadialGradientError? = refusal(inner: grey, outer: grey, radius: 1, falloff: Double.nan)
        #expect(falloff?.prefixed().field == "backdrop.falloff")
        #expect(falloff?.prefixed().value.isNaN == true)
        #expect(refusal(inner: grey, outer: grey, radius: 1, falloff: 1) == nil)
    }
}
