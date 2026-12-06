// RadialGradientEncodingTests — feature R03-G06-05 T-R03G0605-048: `RadialGradient.encodingFields` is the backdrop
// part of a look tier line exactly as the two lit games wrote it before the lift (two vectors, radius, falloff).
import Testing
import VisualCoreMath
import VisualCoreParameters

/// The backdrop's canonical look-encoding fields.
@Suite struct RadialGradientEncodingTests {
    @Test func fieldsMatchTheGamesFormerComposition() throws {
        let inners: [SIMD3<Double>] = [SIMD3<Double>(0.020, 0.025, 0.050), SIMD3<Double>(0, 0, 0),
                                       SIMD3<Double>(1, 0.5, 0.25)]
        let outers: [SIMD3<Double>] = [SIMD3<Double>(0.004, 0.005, 0.012), SIMD3<Double>(1, 1, 1),
                                       SIMD3<Double>(0.1, 0.2, 0.3)]
        let shapes: [(Double, Double)] = [(0.9, 1.6), (1, 1), (0.25, 3.5)]
        for i in 0..<inners.count {
            let gradient: RadialGradient = try RadialGradient(inner: inners[i], outer: outers[i],
                                                              radius: shapes[i].0, falloff: shapes[i].1)
            var former: [String] = [LookEncoding.vector(gradient.inner), LookEncoding.vector(gradient.outer)]
            former += [gradient.radius, gradient.falloff].map(LookEncoding.number)
            #expect(gradient.encodingFields == former, "gradient \(i)")
            #expect(gradient.encodingFields.count == 4)
            #expect(gradient.encodingFields[2] == LookEncoding.number(shapes[i].0))
        }
    }
}
