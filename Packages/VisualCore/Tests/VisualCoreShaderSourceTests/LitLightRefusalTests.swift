// LitLightRefusalTests — feature R03-G06-05 T-R03G0605-030 (convergence round 1). LitLight.refusal maps every
// LitShadingError that the LitLight initializer actually throws to its field and value: a zero key light gives
// "light.keyLight" 0, a NaN key light gives NaN, key intensity 5 gives 5, ambient ground g 1.5 gives 1.5, specular
// power 0.5 gives 0.5 and specular intensity 2 gives 2. Explicit types, no closures in test data.
import Foundation
import Testing
import VisualCoreShaderSource

/// The valid arguments every case starts from (one replaced per case).
private let validKey: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
private let validSky: SIMD3<Double> = SIMD3<Double>(0.2, 0.4, 0.6)
private let validGround: SIMD3<Double> = SIMD3<Double>(0, 0.1, 0.2)

/// The error LitLight throws for these arguments, or nil when it accepts them.
private func refusalError(keyLight: SIMD3<Double> = validKey, keyIntensity: Double = 0.5,
                          sky: SIMD3<Double> = validSky, ground: SIMD3<Double> = validGround,
                          power: Double = 16, specularIntensity: Double = 0.5) -> LitShadingError? {
    do {
        _ = try LitLight(keyLight: keyLight, keyIntensity: keyIntensity, ambientSky: sky, ambientGround: ground,
                         specularPower: power, specularIntensity: specularIntensity)
        return nil
    } catch {
        return error
    }
}

/// The field and value that LitLight.refusal names for a refusal of these arguments.
@Suite struct LitLightRefusalTests {
    @Test func zeroKeyLightNamesTheLengthSquared() throws {
        let key: SIMD3<Double> = .zero
        let error: LitShadingError = try #require(refusalError(keyLight: key))
        #expect(error == .keyLight)
        let named: (field: String, value: Double) =
            LitLight.refusal(error, keyLight: key, ambientSky: validSky, ambientGround: validGround)
        #expect(named.field == "light.keyLight")
        #expect(named.value == 0)
    }

    @Test func nanKeyLightNamesNaN() throws {
        let key: SIMD3<Double> = SIMD3<Double>(Double.nan, 0, 1)
        let error: LitShadingError = try #require(refusalError(keyLight: key))
        #expect(error == .keyLight)
        let named: (field: String, value: Double) =
            LitLight.refusal(error, keyLight: key, ambientSky: validSky, ambientGround: validGround)
        #expect(named.field == "light.keyLight")
        #expect(named.value.isNaN)
    }

    @Test func keyIntensityNamesTheValue() throws {
        let error: LitShadingError = try #require(refusalError(keyIntensity: 5))
        #expect(error == .keyIntensity(5))
        let named: (field: String, value: Double) =
            LitLight.refusal(error, keyLight: validKey, ambientSky: validSky, ambientGround: validGround)
        #expect(named.field == "light.keyIntensity")
        #expect(named.value == 5)
    }

    @Test func ambientGroundGreenNamesTheFirstRefusedChannel() throws {
        let ground: SIMD3<Double> = SIMD3<Double>(0, 1.5, 0.2)
        let error: LitShadingError = try #require(refusalError(ground: ground))
        #expect(error == .ambient)
        let named: (field: String, value: Double) =
            LitLight.refusal(error, keyLight: validKey, ambientSky: validSky, ambientGround: ground)
        #expect(named.field == "light.ambient")
        #expect(named.value == 1.5)
    }

    @Test func specularPowerNamesTheValue() throws {
        let error: LitShadingError = try #require(refusalError(power: 0.5))
        #expect(error == .specularPower(0.5))
        let named: (field: String, value: Double) =
            LitLight.refusal(error, keyLight: validKey, ambientSky: validSky, ambientGround: validGround)
        #expect(named.field == "light.specularPower")
        #expect(named.value == 0.5)
    }

    @Test func specularIntensityNamesTheValue() throws {
        let error: LitShadingError = try #require(refusalError(specularIntensity: 2))
        #expect(error == .specularIntensity(2))
        let named: (field: String, value: Double) =
            LitLight.refusal(error, keyLight: validKey, ambientSky: validSky, ambientGround: validGround)
        #expect(named.field == "light.specularIntensity")
        #expect(named.value == 2)
    }

    @Test func validArgumentsAreAccepted() {
        #expect(refusalError() == nil)
    }
}
