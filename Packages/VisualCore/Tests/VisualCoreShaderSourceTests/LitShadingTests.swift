// LitShadingTests — feature R03-G02-05 T-R03G0205-004 (FR-R03G0205-001; data-model.md §LitLight and LitShading;
// research D6): LitLight refusals, the base term at hand-computed points, the zero-vector guards, the luminance cap
// and the sRGB encode. Expected values are worked out by hand in the comments; tolerance 1e-12 unless noted.
import Foundation
import Testing
@testable import VisualCoreShaderSource

private let tolerance: Double = 1e-12

/// Key (0, 0, 2) → stored (0, 0, 1); key intensity 0.5; sky (0.2, 0.4, 0.6); ground (0, 0.1, 0.2); sky − ground
/// (0.2, 0.3, 0.4); specular 16 / 0.5.
private func overheadLight() throws -> LitLight {
    try LitLight(keyLight: SIMD3<Double>(0, 0, 2), keyIntensity: 0.5, ambientSky: SIMD3<Double>(0.2, 0.4, 0.6),
                 ambientGround: SIMD3<Double>(0, 0.1, 0.2), specularPower: 16, specularIntensity: 0.5)
}

/// Builds a light from the overhead light with one field replaced (for the refusals).
private func light(keyLight: SIMD3<Double> = SIMD3<Double>(0, 0, 1), keyIntensity: Double = 0.5,
                   sky: SIMD3<Double> = SIMD3<Double>(0.2, 0.4, 0.6), ground: SIMD3<Double> = .zero,
                   power: Double = 16, specularIntensity: Double = 0.5) throws -> LitLight {
    try LitLight(keyLight: keyLight, keyIntensity: keyIntensity, ambientSky: sky, ambientGround: ground,
                 specularPower: power, specularIntensity: specularIntensity)
}

/// The `LitShadingError` thrown by `body`, or nil when it throws nothing or another type.
private func refusal(_ body: () throws -> Void) -> LitShadingError? {
    do {
        try body()
        return nil
    } catch {
        return error as? LitShadingError
    }
}

private func close(_ a: SIMD3<Double>, _ b: SIMD3<Double>, _ limit: Double = tolerance) -> Bool {
    abs(a.x - b.x) <= limit && abs(a.y - b.y) <= limit && abs(a.z - b.z) <= limit
}

@Test func keyLightIsStoredNormalised() throws {
    #expect(try overheadLight().keyLight == SIMD3<Double>(0, 0, 1))
    let tilted: LitLight = try light(keyLight: SIMD3<Double>(3, 0, 4))
    #expect(close(tilted.keyLight, SIMD3<Double>(0.6, 0, 0.8)))
    #expect(LitShading.zeroLengthSquared == 1e-20)
}

@Test func lightRefusesOutOfRangeInputs() {
    #expect(refusal { _ = try light(keyLight: .zero) } == .keyLight)
    #expect(refusal { _ = try light(keyLight: SIMD3<Double>(1e-11, 0, 0)) } == .keyLight)
    #expect(refusal { _ = try light(keyLight: SIMD3<Double>(.infinity, 0, 1)) } == .keyLight)
    #expect(refusal { _ = try light(keyLight: SIMD3<Double>(0, .nan, 1)) } == .keyLight)
    #expect(refusal { _ = try light(keyIntensity: 4.1) } == .keyIntensity(4.1))
    #expect(refusal { _ = try light(keyIntensity: -0.1) } == .keyIntensity(-0.1))
    #expect(refusal { _ = try light(sky: SIMD3<Double>(0.2, 1.1, 0.6)) } == .ambient)
    #expect(refusal { _ = try light(ground: SIMD3<Double>(0, 0, -0.01)) } == .ambient)
    #expect(refusal { _ = try light(ground: SIMD3<Double>(.nan, 0, 0)) } == .ambient)
    #expect(refusal { _ = try light(power: 0.5) } == .specularPower(0.5))
    #expect(refusal { _ = try light(power: 129) } == .specularPower(129))
    #expect(refusal { _ = try light(specularIntensity: -0.1) } == .specularIntensity(-0.1))
    #expect(refusal { _ = try light(specularIntensity: 1.1) } == .specularIntensity(1.1))
    // NaN never equals itself: match the case, then check the value.
    var nanCases: Int = 0
    if case .keyIntensity(let v)? = refusal({ _ = try light(keyIntensity: .nan) }), v.isNaN { nanCases += 1 }
    if case .specularPower(let v)? = refusal({ _ = try light(power: .nan) }), v.isNaN { nanCases += 1 }
    if case .specularIntensity(let v)? = refusal({ _ = try light(specularIntensity: .nan) }), v.isNaN {
        nanCases += 1
    }
    #expect(nanCases == 3)
    // The edges are accepted; the first failing field is reported.
    #expect(refusal { _ = try light(keyIntensity: 4, sky: .one, ground: .zero, power: 128, specularIntensity: 1) }
            == nil)
    #expect(refusal { _ = try light(keyIntensity: 0, power: 1, specularIntensity: 0) } == nil)
    #expect(refusal { _ = try light(keyLight: .zero, keyIntensity: 9, power: 0) } == .keyLight)
}

/// base = ground + (sky − ground) · (0.5 + 0.5 n̂.z) + keyIntensity · max(n̂ · l̂, 0).
@Test func baseMatchesFormulaAtHandComputedPoints() throws {
    let overhead: LitLight = try overheadLight()
    let v: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
    // n up: weight 1 → sky (0.2, 0.4, 0.6); key 0.5 · 1 → (0.7, 0.9, 1.1).
    #expect(close(LitShading.base(normal: SIMD3<Double>(0, 0, 1), toViewer: v, light: overhead),
                  SIMD3<Double>(0.7, 0.9, 1.1)))
    // n down (length 3): weight 0 → ground (0, 0.1, 0.2); key max(−1, 0) = 0.
    #expect(close(LitShading.base(normal: SIMD3<Double>(0, 0, -3), toViewer: v, light: overhead),
                  SIMD3<Double>(0, 0.1, 0.2)))
    // n sideways: weight 0.5 → (0.1, 0.25, 0.4); key 0.
    #expect(close(LitShading.base(normal: SIMD3<Double>(1, 0, 0), toViewer: v, light: overhead),
                  SIMD3<Double>(0.1, 0.25, 0.4)))
    // n (0, 3, 4) → (0, 0.6, 0.8): weight 0.9 → (0.18, 0.37, 0.56); key 0.5 · 0.8 = 0.4 → (0.58, 0.77, 0.96).
    #expect(close(LitShading.base(normal: SIMD3<Double>(0, 3, 4), toViewer: v, light: overhead),
                  SIMD3<Double>(0.58, 0.77, 0.96)))
    // n (4, 0, −3) → (0.8, 0, −0.6): weight 0.2 → (0.04, 0.16, 0.28); key max(−0.6, 0) = 0.
    #expect(close(LitShading.base(normal: SIMD3<Double>(4, 0, -3), toViewer: v, light: overhead),
                  SIMD3<Double>(0.04, 0.16, 0.28)))
    // Key (3, 0, 4) → (0.6, 0, 0.8), intensity 2, ground 0, sky (0.2, 0.4, 0.6); n (1, 0, 0): weight 0.5 →
    // (0.1, 0.2, 0.3); key 2 · 0.6 = 1.2 → (1.3, 1.4, 1.5).
    let tilted: LitLight = try light(keyLight: SIMD3<Double>(3, 0, 4), keyIntensity: 2)
    #expect(close(LitShading.base(normal: SIMD3<Double>(1, 0, 0), toViewer: v, light: tilted),
                  SIMD3<Double>(1.3, 1.4, 1.5)))
    // The base does not depend on the view.
    let n: SIMD3<Double> = SIMD3<Double>(0.3, -0.2, 0.9)
    #expect(LitShading.base(normal: n, toViewer: v, light: tilted)
            == LitShading.base(normal: n, toViewer: SIMD3<Double>(-1, 2, 0), light: tilted))
}

/// specular = 0.5 · max(n̂ · ĥ, 0)^16, ĥ = normalise(l̂ + v̂).
@Test func specularMatchesFormula() throws {
    let overhead: LitLight = try overheadLight()
    let up: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
    // n = v = l: h = up, n · h = 1 → 0.5.
    #expect(abs(LitShading.specular(normal: up, toViewer: up, light: overhead) - 0.5) <= tolerance)
    // v sideways: h = (1, 0, 1)/√2, n · h = 1/√2, (1/√2)^16 = 1/256 → 0.5/256.
    let side: Double = LitShading.specular(normal: up, toViewer: SIMD3<Double>(5, 0, 0), light: overhead)
    #expect(abs(side - 0.5 / 256) <= tolerance)
    // n facing away from h → 0.
    #expect(LitShading.specular(normal: SIMD3<Double>(0, 0, -1), toViewer: up, light: overhead) == 0)
}

@Test func zeroVectorsGiveFiniteOutputAndNoSpecular() throws {
    let overhead: LitLight = try overheadLight()
    let up: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
    let tiny: SIMD3<Double> = SIMD3<Double>(1e-11, 0, 0)
    // Zero (or below 1e-20 squared) normal: weight 0.5, no key → ambient midpoint (0.1, 0.25, 0.4).
    for n in [SIMD3<Double>.zero, tiny] {
        let base: SIMD3<Double> = LitShading.base(normal: n, toViewer: up, light: overhead)
        #expect(close(base, SIMD3<Double>(0.1, 0.25, 0.4)))
        #expect(LitShading.specular(normal: n, toViewer: up, light: overhead) == 0)
    }
    // Zero view: no specular; the base is unchanged.
    #expect(LitShading.specular(normal: up, toViewer: .zero, light: overhead) == 0)
    #expect(LitShading.specular(normal: up, toViewer: tiny, light: overhead) == 0)
    #expect(close(LitShading.base(normal: up, toViewer: .zero, light: overhead), SIMD3<Double>(0.7, 0.9, 1.1)))
    // View opposite the key light: l̂ + v̂ = 0, the half vector is zero → no specular.
    #expect(LitShading.specular(normal: up, toViewer: SIMD3<Double>(0, 0, -4), light: overhead) == 0)
    // Everything zero stays finite.
    let all: SIMD3<Double> = LitShading.base(normal: .zero, toViewer: .zero, light: overhead)
    #expect(all.x.isFinite && all.y.isFinite && all.z.isFinite)
}

@Test func luminanceIsRec709() {
    #expect(abs(LitShading.luminance(SIMD3<Double>(1, 1, 1)) - 1) <= tolerance)
    #expect(LitShading.luminance(SIMD3<Double>(1, 0, 0)) == 0.2126)
    #expect(LitShading.luminance(SIMD3<Double>(0, 1, 0)) == 0.7152)
    #expect(LitShading.luminance(SIMD3<Double>(0, 0, 1)) == 0.0722)
}

@Test func capLuminanceKeepsHueAndCaps() {
    // (1, 0.5, 0.25): Y = 0.2126 + 0.3576 + 0.01805 = 0.58825 → scaled by 0.25 / 0.58825.
    let c: SIMD3<Double> = SIMD3<Double>(1, 0.5, 0.25)
    let capped: SIMD3<Double> = LitShading.capLuminance(c, cap: 0.25)
    #expect(abs(LitShading.luminance(c) - 0.58825) <= tolerance)
    #expect(close(capped, c * (0.25 / 0.58825)))
    #expect(abs(LitShading.luminance(capped) - 0.25) <= tolerance)
    #expect(abs(capped.y / capped.x - 0.5) <= tolerance && abs(capped.z / capped.x - 0.25) <= tolerance)
    // At or below the cap: unchanged.
    let dim: SIMD3<Double> = SIMD3<Double>(0.1, 0.1, 0.1)
    #expect(LitShading.capLuminance(dim, cap: 0.25) == dim)
    // Black stays black (the 1e-5 floor avoids a division by zero).
    #expect(LitShading.capLuminance(.zero, cap: 0.25) == .zero)
}

@Test func encodeIsPiecewiseSRGB() {
    let e: SIMD3<Double> = LitShading.encode(SIMD3<Double>(0, 0.0031308, 0.5))
    #expect(e.x == 0)
    // Linear segment up to and including 0.0031308: 12.92 · 0.0031308 = 0.040449936.
    #expect(abs(e.y - 0.040449936) <= tolerance)
    // 1.055 · 0.5^(1/2.4) − 0.055 = 0.7353569830524495.
    #expect(abs(e.z - 0.7353569830524495) <= tolerance)
    let one: SIMD3<Double> = LitShading.encode(SIMD3<Double>(1, 2, -0.5))
    #expect(abs(one.x - 1) <= tolerance)
    #expect(abs(one.y - 1) <= tolerance)
    #expect(one.z == 0)
    #expect(LitShading.encode(SIMD3<Double>(.nan, 0, 0)).x == 0)
}

@Test func equalInputsGiveEqualOutputs() throws {
    let overhead: LitLight = try overheadLight()
    let n: SIMD3<Double> = SIMD3<Double>(0.2, 0.7, 0.4)
    let v: SIMD3<Double> = SIMD3<Double>(-0.1, 0.3, 0.9)
    #expect(LitShading.base(normal: n, toViewer: v, light: overhead)
            == LitShading.base(normal: n, toViewer: v, light: overhead))
    #expect(LitShading.specular(normal: n, toViewer: v, light: overhead)
            == LitShading.specular(normal: n, toViewer: v, light: overhead))
}

// R03-G04-05 T-R03G0405-032: the luminance-preserving fit.
@Test func fittedKeepsInRangeColoursAndRaisesNegatives() {
    #expect(LitShading.fitted(SIMD3<Double>(0.2, 0.5, 1.0)) == SIMD3<Double>(0.2, 0.5, 1.0))
    #expect(LitShading.fitted(SIMD3<Double>(-0.3, 0.5, 0.25)) == SIMD3<Double>(0, 0.5, 0.25))
}

@Test func fittedKeepsLuminanceAndBringsThePeakToOne() {
    // (0.5, 1.2, 2.0): Y = 0.1063 + 0.85824 + 0.1444 = 1.10894 ≥ 1 → white; (0.2, 0.6, 1.6): Y = 0.04252 + 0.42912
    // + 0.11552 = 0.58716, t = 0.6 ÷ 1.01284, the result keeps Y and has blue exactly 1.
    #expect(LitShading.fitted(SIMD3<Double>(0.5, 1.2, 2.0)) == SIMD3<Double>(repeating: 1))
    let c: SIMD3<Double> = SIMD3<Double>(0.2, 0.6, 1.6)
    let f: SIMD3<Double> = LitShading.fitted(c)
    #expect(abs(f.z - 1) <= tolerance)
    #expect(abs(LitShading.luminance(f) - LitShading.luminance(c)) <= tolerance)
    #expect(f.x > c.x && f.y < c.y, "the mix moves each channel towards the grey 0.58716")
}
