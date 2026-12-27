// LitLevelledTests — R03-G17-05 lift T-R03G1705-004 (clarify Q1; research D0; contracts/level.md §Tests):
// `LitShading.levelled(_:luminance:)` equals the inline hue-normalised emission it replaces bit for bit, over the
// twelve wheel hues and a colour grid and in the shape of a pool (level times radial weight); its luminance is the
// level; a colour without positive luminance gives zero; a NaN level propagates. Plain loops, typed `Double` locals,
// no random source.
import Testing
import VisualCoreParameters
import VisualCoreShaderSource

/// The levelled colour against its definition and its documented limits.
@Suite struct LitLevelledTests {
    /// Colours per side of the colour grid (16 × 16 colours).
    static let side: Int = 16
    /// The levels of the grid.
    static let levels: [Double] = [0, 0.25, 0.56, 1, 2.5]

    /// The twelve wheel hues.
    static func hues() -> [SIMD3<Double>] {
        var out: [SIMD3<Double>] = []
        for step in 0..<12 {
            out.append(HueWheel.z12.linear(step: Double(step)))
        }
        return out
    }

    /// Whether every channel of `a` and `b` is equal (`==`).
    static func same(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Bool {
        a.x == b.x && a.y == b.y && a.z == b.z
    }

    /// The levelled colour equals `colour / luminance(colour) * level` bit for bit on every channel.
    @Test func matchesTheFormula() {
        var colours: [SIMD3<Double>] = Self.hues()
        for y in 0..<Self.side {
            for x in 0..<Self.side {
                let r: Double = Double(x) / 15
                let g: Double = 0.5 + 0.5 * Double(y) / 15
                colours.append(SIMD3<Double>(r, g, 0.25))
            }
        }
        var compared: Int = 0
        var unequal: Int = 0
        for colour in colours {
            for level in Self.levels {
                let got: SIMD3<Double> = LitShading.levelled(colour, luminance: level)
                let want: SIMD3<Double> = colour / LitShading.luminance(colour) * level
                compared += 1
                if !Self.same(got, want) { unequal += 1 }
            }
        }
        #expect(compared == (12 + 256) * 5)
        #expect(unequal == 0)
    }

    /// The shape of the pool it replaces: `h / y * (a * w)` with a level a and a radial weight w, bit for bit.
    @Test func matchesTheInlinePoolFormula() {
        var compared: Int = 0
        var unequal: Int = 0
        for h in Self.hues() {
            let y: Double = LitShading.luminance(h)
            for tenth in 1...12 {
                let a: Double = Double(tenth) / 10
                for k in 0..<64 {
                    let w: Double = Double(k) / 63
                    let got: SIMD3<Double> = LitShading.levelled(h, luminance: a * w)
                    let want: SIMD3<Double> = h / y * (a * w)
                    compared += 1
                    if !Self.same(got, want) { unequal += 1 }
                }
            }
        }
        #expect(compared == 12 * 12 * 64)
        #expect(unequal == 0)
    }

    /// The luminance of the levelled colour is the level within 1e-12 · max(1, level).
    @Test func luminanceIsTheLevel() {
        var worst: Double = 0
        for h in Self.hues() {
            for quarter in 0...10 {
                let level: Double = 0.25 * Double(quarter)
                let got: Double = LitShading.luminance(LitShading.levelled(h, luminance: level))
                worst = max(worst, abs(got - level) / max(1, level))
            }
        }
        #expect(worst <= 1e-12)
    }

    /// Black (luminance 0) and a colour of negative luminance give the zero colour.
    @Test func zeroAndBlackGiveZero() {
        #expect(Self.same(LitShading.levelled(.zero, luminance: 1), .zero))
        #expect(Self.same(LitShading.levelled(SIMD3<Double>(-1, 0, 0), luminance: 1), .zero))
    }

    /// A NaN level gives NaN on every channel (documented: no refusal, the input propagates).
    @Test func nanPropagates() {
        let got: SIMD3<Double> = LitShading.levelled(SIMD3<Double>(0.5, 0, 1), luminance: Double.nan)
        #expect(got.x.isNaN)
        #expect(got.y.isNaN)
        #expect(got.z.isNaN)
    }
}
