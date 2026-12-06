// RadialGradientChannelTests — feature R03-G06-05 T-R03G0605-031 (convergence round 1). RadialGradient.firstChannel:
// nil when every channel is at or below the cap; the first channel above it, in the order inner r, g, b, outer r, g, b,
// named "<prefix>.<inner|outer>.<channel>" with its value; the prefix defaults to "backdrop". Explicit types.
import Foundation
import Testing
import VisualCoreParameters

/// The cap of the tests (every channel of a valid gradient is in 0 … 1, so the cap is below 1).
private let cap: Double = 0.5

/// The backdrop brightness check (RadialGradient.firstChannel(above:prefix:)).
@Suite struct RadialGradientChannelTests {
    @Test func gradientWithinTheCapGivesNil() throws {
        let gradient: RadialGradient = try RadialGradient(inner: SIMD3<Double>(0.5, 0.2, 0.1),
                                                          outer: SIMD3<Double>(0, 0.3, 0.5), radius: 1, falloff: 1)
        #expect(gradient.firstChannel(above: cap) == nil)
    }

    @Test func outerGreenAboveTheCapIsNamed() throws {
        let gradient: RadialGradient = try RadialGradient(inner: SIMD3<Double>(0.1, 0.2, 0.3),
                                                          outer: SIMD3<Double>(0.1, 0.8, 0.2), radius: 1, falloff: 1)
        let found: (field: String, value: Double) = try #require(gradient.firstChannel(above: cap))
        #expect(found.field == "backdrop.outer.g")
        #expect(found.value == 0.8)
    }

    @Test func innerRedComesBeforeOuterBlue() throws {
        let gradient: RadialGradient = try RadialGradient(inner: SIMD3<Double>(0.9, 0.2, 0.3),
                                                          outer: SIMD3<Double>(0.1, 0.2, 0.7), radius: 1, falloff: 1)
        let found: (field: String, value: Double) = try #require(gradient.firstChannel(above: cap))
        #expect(found.field == "backdrop.inner.r")
        #expect(found.value == 0.9)
    }

    @Test func customPrefixIsUsed() throws {
        let gradient: RadialGradient = try RadialGradient(inner: SIMD3<Double>(0.1, 0.2, 0.6),
                                                          outer: SIMD3<Double>(0, 0, 0), radius: 1, falloff: 1)
        let found: (field: String, value: Double) = try #require(gradient.firstChannel(above: cap, prefix: "sky"))
        #expect(found.field == "sky.inner.b")
        #expect(found.value == 0.6)
    }

    @Test func channelEqualToTheCapIsAccepted() throws {
        let gradient: RadialGradient = try RadialGradient(inner: SIMD3<Double>(0.5, 0.5, 0.5),
                                                          outer: SIMD3<Double>(0.5, 0.5, 0.5), radius: 1, falloff: 1)
        #expect(gradient.firstChannel(above: cap) == nil)
    }
}
