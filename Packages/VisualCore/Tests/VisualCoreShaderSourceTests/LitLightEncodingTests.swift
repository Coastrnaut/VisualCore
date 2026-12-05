// LitLightEncodingTests — feature R03-G05-05 T-R03G0505-037 (agent K): `LitLight.encodingFields` holds the twelve
// light values in the order of the five lit games' tier lines, each written as the copies wrote them
// (`String(format: "%.17g", value)`, Prism Symphony's and Ripple Clockwork's private `number`), and joined it equals
// the copies' vector form (three numbers one space apart, Color Alchemy Spires' and Harmonic Archipelago's
// `LookEncoding.vector`). Literal expectations use exactly representable values. No clock, no random source.
import Foundation
import Testing
import VisualCoreShaderSource

@Suite struct LitLightEncodingTests {
    /// Key (0, 0, 2) → stored (0, 0, 1); exactly representable values elsewhere, so the text is short.
    @Test func exactValuesGiveLiteralFields() throws {
        let light: LitLight = try LitLight(keyLight: SIMD3<Double>(0, 0, 2), keyIntensity: 0.5,
                                           ambientSky: SIMD3<Double>(0.25, 0.5, 0.75),
                                           ambientGround: SIMD3<Double>(0, 0.125, 1), specularPower: 48,
                                           specularIntensity: 0.375)
        let expected: [String] = ["0", "0", "1", "0.5", "0.25", "0.5", "0.75", "0", "0.125", "1", "48", "0.375"]
        #expect(light.encodingFields == expected)
    }

    /// The standard key of Color Alchemy Spires and Prism Symphony, normalised: every field is the copies' `%.17g`
    /// text of the stored value, in the copies' order, and the joined fields equal the vector form.
    @Test func fieldsEqualTheCopiesText() throws {
        let light: LitLight = try LitLight(keyLight: SIMD3<Double>(0.35, -0.45, 0.82), keyIntensity: 0.9,
                                           ambientSky: SIMD3<Double>(0.10, 0.11, 0.14),
                                           ambientGround: SIMD3<Double>(0.03, 0.03, 0.04), specularPower: 48,
                                           specularIntensity: 0.35)
        let values: [Double] = [
            light.keyLight.x, light.keyLight.y, light.keyLight.z, light.keyIntensity,
            light.ambientSky.x, light.ambientSky.y, light.ambientSky.z,
            light.ambientGround.x, light.ambientGround.y, light.ambientGround.z,
            light.specularPower, light.specularIntensity,
        ]
        var copied: [String] = []
        for value in values {
            copied.append(String(format: "%.17g", value))
        }
        #expect(light.encodingFields.count == 12)
        #expect(light.encodingFields == copied)
        // The vector form: "x y z" per vector, the scalars apart.
        var vectorForm: [String] = []
        for vector in [light.keyLight, light.ambientSky, light.ambientGround] {
            vectorForm.append([vector.x, vector.y, vector.z].map { String(format: "%.17g", $0) }
                .joined(separator: " "))
        }
        let joinedCopy: String = [vectorForm[0], copied[3], vectorForm[1], vectorForm[2], copied[10], copied[11]]
            .joined(separator: " ")
        #expect(light.encodingFields.joined(separator: " ") == joinedCopy)
        for (index, field) in light.encodingFields.enumerated() {
            #expect(Double(field) == values[index], "field \(index) round-trips")
        }
    }
}
