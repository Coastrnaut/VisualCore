// SurfaceShadingTests — feature R03-F05 T-R03F05-002 (rim emission, thin film, ghost fade; refusals per data-model).
import Foundation
import Testing
@testable import VisualCoreShaderSource

@Test func rimIsZeroFacingOnAndIntensityAtGrazing() throws {
    let n: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
    let facing: Double = try SurfaceShading.rimEmission(normal: n, toViewer: n, power: 2, intensity: 3)
    #expect(abs(facing) < 1e-12)
    let grazing: Double = try SurfaceShading.rimEmission(normal: SIMD3<Double>(2, 0, 0), toViewer: n,
                                                         power: 2, intensity: 3)
    #expect(abs(grazing - 3) < 1e-12)
    let away: Double = try SurfaceShading.rimEmission(normal: SIMD3<Double>(0, 0, -1), toViewer: n,
                                                      power: 4, intensity: 1.5)
    #expect(abs(away - 1.5) < 1e-12)
}

@Test func rimOfZeroVectorIsZero() throws {
    let zero: SIMD3<Double> = .zero
    let v: SIMD3<Double> = SIMD3<Double>(1, 0, 0)
    #expect(try SurfaceShading.rimEmission(normal: zero, toViewer: v, power: 2, intensity: 1) == 0)
    #expect(try SurfaceShading.rimEmission(normal: v, toViewer: zero, power: 2, intensity: 1) == 0)
}

@Test func thinFilmIsFiniteAndWithinUnitRangeOnGrid() throws {
    let indices: [Double] = [1.33, 1.8]
    for index in indices {
        for i in 0..<10 {
            for j in 0..<10 {
                let cosTheta: Double = Double(i) / 9
                let thickness: Double = 100 + 900 * Double(j) / 9
                let rgb: SIMD3<Double> = try SurfaceShading.thinFilm(cosTheta: cosTheta, thicknessNm: thickness,
                                                                     filmIndex: index)
                for channel in 0..<3 {
                    #expect(rgb[channel].isFinite)
                    #expect(rgb[channel] >= 0 && rgb[channel] <= 1)
                }
            }
        }
    }
}

@Test func thinFilmSweepAtNormalIncidenceHasThreeDominantChannels() throws {
    var dominant: Set<Int> = []
    for step in 0..<91 {
        let thickness: Double = 100 + 10 * Double(step)
        let rgb: SIMD3<Double> = try SurfaceShading.thinFilm(cosTheta: 1, thicknessNm: thickness, filmIndex: 1.33)
        var best: Int = 0
        for channel in 1..<3 where rgb[channel] > rgb[best] { best = channel }
        dominant.insert(best)
    }
    #expect(dominant.count >= 3)
}

@Test func wavelengthsAreRedGreenBlue() {
    #expect(SurfaceShading.wavelengthsNm == SIMD3<Double>(650, 532, 450))
}

@Test func ghostFadesFromOneToZeroMonotonically() throws {
    #expect(try SurfaceShading.ghostFade(age: 0, life: 2, curve: 1.5) == 1)
    #expect(try SurfaceShading.ghostFade(age: 2, life: 2, curve: 1.5) == 0)
    #expect(try SurfaceShading.ghostFade(age: 5, life: 2, curve: 1.5) == 0)
    var previous: Double = 1
    for sample in 0..<64 {
        let age: Double = 2 * Double(sample) / 63
        let value: Double = try SurfaceShading.ghostFade(age: age, life: 2, curve: 2.5)
        #expect(value <= previous)
        #expect(value >= 0 && value <= 1)
        previous = value
    }
}

@Test func refusesRimInputsOutOfRange() {
    let n: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
    #expect(throws: SurfaceShadingError.power(0.4)) {
        try SurfaceShading.rimEmission(normal: n, toViewer: n, power: 0.4, intensity: 1)
    }
    #expect(throws: SurfaceShadingError.power(17)) {
        try SurfaceShading.rimEmission(normal: n, toViewer: n, power: 17, intensity: 1)
    }
    #expect(throws: SurfaceShadingError.intensity(-1)) {
        try SurfaceShading.rimEmission(normal: n, toViewer: n, power: 2, intensity: -1)
    }
}

@Test func refusesThinFilmInputsOutOfRange() {
    #expect(throws: SurfaceShadingError.cosTheta(1.1)) {
        try SurfaceShading.thinFilm(cosTheta: 1.1, thicknessNm: 500, filmIndex: 1.33)
    }
    #expect(throws: SurfaceShadingError.thickness(99)) {
        try SurfaceShading.thinFilm(cosTheta: 1, thicknessNm: 99, filmIndex: 1.33)
    }
    #expect(throws: SurfaceShadingError.thickness(1001)) {
        try SurfaceShading.thinFilm(cosTheta: 1, thicknessNm: 1001, filmIndex: 1.33)
    }
    #expect(throws: SurfaceShadingError.filmIndex(1.1)) {
        try SurfaceShading.thinFilm(cosTheta: 1, thicknessNm: 500, filmIndex: 1.1)
    }
    #expect(throws: SurfaceShadingError.filmIndex(2.1)) {
        try SurfaceShading.thinFilm(cosTheta: 1, thicknessNm: 500, filmIndex: 2.1)
    }
    #expect((try? SurfaceShading.thinFilm(cosTheta: 0, thicknessNm: 100, filmIndex: 1.2)) != nil)
    #expect((try? SurfaceShading.thinFilm(cosTheta: 1, thicknessNm: 1000, filmIndex: 2.0)) != nil)
}

@Test func refusesGhostInputsOutOfRange() {
    #expect(throws: SurfaceShadingError.age(-1)) { try SurfaceShading.ghostFade(age: -1, life: 1, curve: 1) }
    #expect(throws: SurfaceShadingError.life(0)) { try SurfaceShading.ghostFade(age: 0, life: 0, curve: 1) }
    #expect(throws: SurfaceShadingError.curve(0.4)) { try SurfaceShading.ghostFade(age: 0, life: 1, curve: 0.4) }
    #expect(throws: SurfaceShadingError.curve(4.1)) { try SurfaceShading.ghostFade(age: 0, life: 1, curve: 4.1) }
}
