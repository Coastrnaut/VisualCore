// LitLampTests — R03-G16-05 lift T-R03G1605-004 (clarify Q6; research D0, D10; contracts/lamp.md §Tests):
// `LitShading.lamp(colour:albedo:base:specular:core:)` equals the inline lamp expression it replaces bit for bit over a
// grid of colours, albedos, shared base terms, speculars and cores; with core 0 it is the plain lit term; the core adds
// the colour times the core; a NaN core propagates. Plain loops, typed `Double` locals, no random source.
import Testing
import VisualCoreShaderSource

/// The lamp term against its definition and its documented limits.
@Suite struct LitLampTests {
    /// Colours per side of the colour grid (16 × 16 colours).
    static let side: Int = 16
    /// The albedos of the grid.
    static let albedos: [Double] = [0, 0.15, 0.30]
    /// The speculars of the grid, 0 … 0.35 (applied on every channel).
    static let speculars: [Double] = [0, 0.1, 0.2, 0.35]
    /// The cores of the grid, 0 … 1.6.
    static let cores: [Double] = [0, 0.4, 0.8, 1.2, 1.6]
    /// The eight normals whose shared base terms are used, the zero normal (guarded base) included.
    static let normals: [SIMD3<Double>] = [
        SIMD3<Double>(0, 0, 1), SIMD3<Double>(1, 0, 0), SIMD3<Double>(0, 1, 0), SIMD3<Double>(-1, 0, 0),
        SIMD3<Double>(0, 0, -1), SIMD3<Double>(1, 1, 1), SIMD3<Double>(0.3, -0.4, 0.866), SIMD3<Double>(0, 0, 0)
    ]

    /// A checked light for the base terms: an oblique key of intensity 1.2 and a cool hemisphere ambient.
    ///
    /// - Throws: `LitShadingError` (never, the values are in range).
    static func light() throws -> LitLight {
        try LitLight(keyLight: SIMD3<Double>(0.3, -0.4, 0.866), keyIntensity: 1.2,
                     ambientSky: SIMD3<Double>(0.30, 0.35, 0.50), ambientGround: SIMD3<Double>(0.05, 0.04, 0.03),
                     specularPower: 24, specularIntensity: 0.35)
    }

    /// The shared base term of each normal, seen from straight above.
    ///
    /// - Throws: `LitShadingError` from ``light()``.
    static func bases() throws -> [SIMD3<Double>] {
        let lit: LitLight = try light()
        var out: [SIMD3<Double>] = []
        for normal in normals {
            out.append(LitShading.base(normal: normal, toViewer: SIMD3<Double>(0, 0, 1), light: lit))
        }
        return out
    }

    /// The colour of grid cell (i, j): red i/15, green j/15, blue 0.25 … 0.75 by (i + j) mod 16.
    static func colour(_ i: Int, _ j: Int) -> SIMD3<Double> {
        let r: Double = Double(i) / 15
        let g: Double = Double(j) / 15
        let b: Double = 0.25 + 0.5 * Double((i + j) % 16) / 15
        return SIMD3<Double>(r, g, b)
    }

    /// Every channel of `a` within `limit` of `b`.
    static func close(_ a: SIMD3<Double>, _ b: SIMD3<Double>, _ limit: Double) -> Bool {
        abs(a.x - b.x) <= limit && abs(a.y - b.y) <= limit && abs(a.z - b.z) <= limit
    }

    /// The lamp equals `colour * (albedo * base + SIMD3(repeating: core)) + specular` bit for bit on every channel.
    @Test func matchesTheFormula() throws {
        let bases: [SIMD3<Double>] = try Self.bases()
        var compared: Int = 0
        var unequal: Int = 0
        for i in 0..<Self.side {
            for j in 0..<Self.side {
                let colour: SIMD3<Double> = Self.colour(i, j)
                for albedo in Self.albedos {
                    for base in bases {
                        for s in Self.speculars {
                            let specular: SIMD3<Double> = SIMD3<Double>(repeating: s)
                            for core in Self.cores {
                                let got: SIMD3<Double> = LitShading.lamp(colour: colour, albedo: albedo, base: base,
                                                                         specular: specular, core: core)
                                let inline: SIMD3<Double> = colour * (albedo * base
                                    + SIMD3<Double>(repeating: core)) + specular
                                compared += 1
                                if got.x != inline.x || got.y != inline.y || got.z != inline.z { unequal += 1 }
                            }
                        }
                    }
                }
            }
        }
        #expect(compared == 256 * 3 * 8 * 4 * 5)
        #expect(unequal == 0)
    }

    /// Core 0 gives the plain lit term `colour * albedo * base + specular` within 1e-15 per channel.
    @Test func zeroCoreIsTheLitTerm() throws {
        let bases: [SIMD3<Double>] = try Self.bases()
        var worst: Double = 0
        for i in 0..<Self.side {
            for j in 0..<Self.side {
                let colour: SIMD3<Double> = Self.colour(i, j)
                for albedo in Self.albedos {
                    for base in bases {
                        let specular: SIMD3<Double> = SIMD3<Double>(repeating: 0.2)
                        let got: SIMD3<Double> = LitShading.lamp(colour: colour, albedo: albedo, base: base,
                                                                 specular: specular, core: 0)
                        let lit: SIMD3<Double> = colour * albedo * base + specular
                        for c in 0..<3 { worst = max(worst, abs(got[c] - lit[c])) }
                    }
                }
            }
        }
        #expect(worst <= 1e-15)
    }

    /// lamp(core k) − lamp(core 0) equals colour · k within 1e-12 per channel.
    @Test func coreAddsTheColour() throws {
        let bases: [SIMD3<Double>] = try Self.bases()
        var failures: Int = 0
        for i in 0..<Self.side {
            for j in 0..<Self.side {
                let colour: SIMD3<Double> = Self.colour(i, j)
                for base in bases {
                    let specular: SIMD3<Double> = SIMD3<Double>(repeating: 0.35)
                    let dark: SIMD3<Double> = LitShading.lamp(colour: colour, albedo: 0.15, base: base,
                                                              specular: specular, core: 0)
                    for core in Self.cores {
                        let bright: SIMD3<Double> = LitShading.lamp(colour: colour, albedo: 0.15, base: base,
                                                                    specular: specular, core: core)
                        let added: SIMD3<Double> = colour * core
                        if !Self.close(bright - dark, added, 1e-12) { failures += 1 }
                    }
                }
            }
        }
        #expect(failures == 0)
    }

    /// A NaN core gives NaN on every channel (documented: no refusal, the input propagates).
    @Test func nanPropagates() {
        let nan: Double = Double.nan
        let got: SIMD3<Double> = LitShading.lamp(colour: SIMD3<Double>(0.5, 0, 1), albedo: 0.15,
                                                 base: SIMD3<Double>(0.4, 0.5, 0.6),
                                                 specular: SIMD3<Double>(repeating: 0.1), core: nan)
        #expect(got.x.isNaN)
        #expect(got.y.isNaN)
        #expect(got.z.isNaN)
    }
}
