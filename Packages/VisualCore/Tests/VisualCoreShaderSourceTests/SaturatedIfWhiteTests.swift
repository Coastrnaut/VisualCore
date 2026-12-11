// SaturatedIfWhiteTests — R03-G08-06 lift M7: LitShading.saturatedIfWhite equals Bessel Fountain's R03-G07-06
// `FountainShading.saturatedIfWhite` body (role ÷ its largest channel when the colour's luminance reaches 1, the
// colour unchanged otherwise) on fixed inputs at, below and above the threshold, and for roles without a positive
// channel.
import Foundation
import Testing
@testable import VisualCoreShaderSource

/// Bessel Fountain's R03-G07-06 body, kept verbatim as the reference.
private func reference(_ c: SIMD3<Double>, role: SIMD3<Double>) -> SIMD3<Double> {
    let peak: Double = max(role.x, role.y, role.z)
    guard LitShading.luminance(c) >= 1, peak > 0 else { return c }
    return role / peak
}

@Test func saturatedIfWhiteEqualsTheFountainBody() {
    let colours: [SIMD3<Double>] = [SIMD3(0.2, 0.3, 0.4), SIMD3(1, 1, 1), SIMD3(0.9999, 1, 1), SIMD3(2, 3, 0.5),
                                    SIMD3(0, 1.4, 0), SIMD3(5, 0, 0), SIMD3(-1, 0.5, 0.2)]
    let roles: [SIMD3<Double>] = [SIMD3(1.0, 0.80, 0.35), SIMD3(0.2, 0.9, 1.0), SIMD3(0, 0, 0), SIMD3(-1, -2, -3),
                                  SIMD3(0.5, 0.5, 0.5)]
    for c in colours {
        for role in roles {
            #expect(LitShading.saturatedIfWhite(c, role: role) == reference(c, role: role))
        }
    }
}

@Test func saturatedIfWhiteSaturatesOnlyAtTheThreshold() {
    let gold: SIMD3<Double> = SIMD3(1.0, 0.80, 0.35)
    #expect(LitShading.saturatedIfWhite(SIMD3(1, 1, 1), role: gold) == gold)
    let below: SIMD3<Double> = SIMD3(0.5, 0.5, 0.5)
    #expect(LitShading.saturatedIfWhite(below, role: gold) == below)
    let half: SIMD3<Double> = SIMD3(0.4, 0.2, 0.1)
    let scaled: SIMD3<Double> = LitShading.saturatedIfWhite(SIMD3(3, 3, 3), role: half)
    #expect(scaled == SIMD3(1, 0.5, 0.25))
    #expect(LitShading.saturatedIfWhite(SIMD3(3, 3, 3), role: .zero) == SIMD3(3, 3, 3))
}
