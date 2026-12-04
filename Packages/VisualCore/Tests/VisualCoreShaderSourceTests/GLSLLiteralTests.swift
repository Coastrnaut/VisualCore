// GLSLLiteralTests — R03-G04-05 T-R03G0405-031: the shared GLSL literal text.
import Testing
import VisualCoreShaderSource

@Test func floatLiteralsHaveAPointOrAnExponent() {
    #expect(GLSLLiteral.float(1) == "1.0")
    #expect(GLSLLiteral.float(0) == "0.0")
    #expect(GLSLLiteral.float(-2) == "-2.0")
    #expect(GLSLLiteral.float(0.26) == "0.26")
    #expect(GLSLLiteral.float(1e-05) == "1e-05")
    #expect(GLSLLiteral.float(1e20) == "1e+20")
}

@Test func floatLiteralsRoundTrip() {
    let values: [Double] = [0.1, 1.0 / 3.0, 2.718281828459045, 1234.5, -0.0625, 6.02e23]
    for value in values {
        #expect(Double(GLSLLiteral.float(value)) == value, "\(value)")
    }
}

@Test func nonFiniteValuesGiveZero() {
    #expect(GLSLLiteral.float(.nan) == "0.0")
    #expect(GLSLLiteral.float(.infinity) == "0.0")
    #expect(GLSLLiteral.float(-.infinity) == "0.0")
}

@Test func vec3JoinsThreeFloatLiterals() {
    #expect(GLSLLiteral.vec3(SIMD3<Double>(0.5, 0.6, 1)) == "vec3(0.5, 0.6, 1.0)")
}
