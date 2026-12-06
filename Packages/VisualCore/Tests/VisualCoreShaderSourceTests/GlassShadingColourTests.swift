// GlassShadingColourTests — feature R03-G06-05 T-R03G0605-045 (convergence round 3). GlassShading.colour: bit-equal
// to the explicit composition tint · albedo · lit + specular + tint · rim + film(facing) ·
// (filmStrength · (1 − facing)^edgePower) over 64 fixed normals (front, grazing and back-facing, unit and scaled)
// and four looks; filmStrength 0 leaves no sheen term (tint · albedo · lit + specular + tint · rim); a zero normal
// gives facing 0 and rim 0. Pure CPU; deterministic grid, explicit types, plain loops.
import Foundation
import Testing
@testable import VisualCoreShaderSource

/// One look of the composition test: the glass constants a game passes to `GlassShading.colour`.
private struct GlassLook: Sendable {
    let tint: SIMD3<Double>
    let albedo: Double
    let rimPower: Double
    let rimIntensity: Double
    let thicknessNm: Double
    let filmIndex: Double
    let filmStrength: Double
    let edgePower: Double
}

/// `GlassShading.colour(tint:albedo:lit:specular:normal:toViewer:…)`, the uncapped lit glass colour.
@Suite struct GlassShadingColourTests {
    /// The viewer direction of every case (not unit, not axis-aligned).
    static let toViewer: SIMD3<Double> = SIMD3<Double>(0.2, 0.1, 1)
    /// The diffuse light of every case.
    static let lit: SIMD3<Double> = SIMD3<Double>(0.8, 0.7, 0.6)
    /// The specular term of every case.
    static let specular: SIMD3<Double> = SIMD3<Double>(0.05, 0.1, 0.15)

    /// 64 normals on a fixed grid: 8 polar angles 0 … π times 8 azimuths, every second one scaled by 2.5.
    static func normals() -> [SIMD3<Double>] {
        var result: [SIMD3<Double>] = []
        for i in 0..<64 {
            let polar: Double = Double(i % 8) * Double.pi / 7
            let azimuth: Double = Double(i / 8) * Double.pi / 4
            let unit: SIMD3<Double> = SIMD3<Double>(sin(polar) * cos(azimuth), sin(polar) * sin(azimuth), cos(polar))
            let scale: Double = i % 2 == 0 ? 1 : 2.5
            result.append(unit * scale)
        }
        return result
    }

    /// Four looks inside every range of the shading terms (rim power 0.5 … 16, thickness 100 … 1,000 nm, film index
    /// 1.2 … 2.0), one with no film.
    fileprivate static let looks: [GlassLook] = [
        GlassLook(tint: SIMD3<Double>(0.9, 0.95, 1), albedo: 0.6, rimPower: 3, rimIntensity: 0.4, thicknessNm: 420,
                  filmIndex: 1.45, filmStrength: 0.35, edgePower: 2),
        GlassLook(tint: SIMD3<Double>(1, 0.8, 0.6), albedo: 0.9, rimPower: 0.5, rimIntensity: 1.2, thicknessNm: 100,
                  filmIndex: 1.2, filmStrength: 1, edgePower: 0.5),
        GlassLook(tint: SIMD3<Double>(0.5, 0.7, 0.9), albedo: 0.3, rimPower: 16, rimIntensity: 0, thicknessNm: 1000,
                  filmIndex: 2, filmStrength: 0.1, edgePower: 4),
        GlassLook(tint: SIMD3<Double>(1, 1, 1), albedo: 1, rimPower: 2, rimIntensity: 0.25, thicknessNm: 600,
                  filmIndex: 1.6, filmStrength: 0, edgePower: 1),
    ]

    /// The explicit composition of the shared terms, in the same order as the function under test.
    fileprivate static func composed(look: GlassLook, normal: SIMD3<Double>) -> SIMD3<Double> {
        let facing: Double = GlassShading.facing(normal: normal, toViewer: toViewer)
        let rim: Double = GlassShading.rim(normal: normal, toViewer: toViewer, power: look.rimPower,
                                           intensity: look.rimIntensity)
        let film: SIMD3<Double> = GlassShading.film(cosTheta: facing, thicknessNm: look.thicknessNm,
                                                    filmIndex: look.filmIndex, strength: look.filmStrength)
        let sheen: SIMD3<Double> = film * (look.filmStrength * Foundation.pow(1 - facing, look.edgePower))
        return look.tint * look.albedo * lit + specular + look.tint * rim + sheen
    }

    /// The function under test at `look` and `normal`.
    fileprivate static func colour(look: GlassLook, normal: SIMD3<Double>) -> SIMD3<Double> {
        GlassShading.colour(tint: look.tint, albedo: look.albedo, lit: lit, specular: specular, normal: normal,
                            toViewer: toViewer, rimPower: look.rimPower, rimIntensity: look.rimIntensity,
                            thicknessNm: look.thicknessNm, filmIndex: look.filmIndex,
                            filmStrength: look.filmStrength, edgePower: look.edgePower)
    }

    @Test func colourIsBitEqualToTheExplicitComposition() {
        let normals: [SIMD3<Double>] = Self.normals()
        #expect(normals.count == 64)
        var lookIndex: Int = 0
        for look in Self.looks {
            var normalIndex: Int = 0
            for normal in normals {
                let actual: SIMD3<Double> = Self.colour(look: look, normal: normal)
                let expected: SIMD3<Double> = Self.composed(look: look, normal: normal)
                #expect(actual == expected, "look \(lookIndex) normal \(normalIndex)")
                normalIndex += 1
            }
            lookIndex += 1
        }
    }

    @Test func zeroFilmStrengthLeavesNoSheenTerm() {
        let base: GlassLook = Self.looks[0]
        let look: GlassLook = GlassLook(tint: base.tint, albedo: base.albedo, rimPower: base.rimPower,
                                        rimIntensity: base.rimIntensity, thicknessNm: base.thicknessNm,
                                        filmIndex: base.filmIndex, filmStrength: 0, edgePower: base.edgePower)
        var normalIndex: Int = 0
        for normal in Self.normals() {
            let rim: Double = GlassShading.rim(normal: normal, toViewer: Self.toViewer, power: look.rimPower,
                                               intensity: look.rimIntensity)
            let expected: SIMD3<Double> = look.tint * look.albedo * Self.lit + Self.specular + look.tint * rim
            #expect(Self.colour(look: look, normal: normal) == expected, "normal \(normalIndex)")
            normalIndex += 1
        }
    }

    @Test func zeroNormalGivesNoFacingAndNoRim() {
        let zero: SIMD3<Double> = .zero
        #expect(GlassShading.facing(normal: zero, toViewer: Self.toViewer) == 0)
        for look in Self.looks {
            let rim: Double = GlassShading.rim(normal: zero, toViewer: Self.toViewer, power: look.rimPower,
                                               intensity: look.rimIntensity)
            #expect(rim == 0)
            #expect(Self.colour(look: look, normal: zero) == Self.composed(look: look, normal: zero))
        }
        let noFilm: GlassLook = Self.looks[3]
        let expected: SIMD3<Double> = noFilm.tint * noFilm.albedo * Self.lit + Self.specular
        #expect(Self.colour(look: noFilm, normal: zero) == expected)
    }
}
